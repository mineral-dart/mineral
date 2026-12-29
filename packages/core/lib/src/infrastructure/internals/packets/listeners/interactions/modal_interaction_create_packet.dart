import 'package:collection/collection.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/attachment.dart';
import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/components/component.dart';
import 'package:mineral/src/api/common/components/custom_id_pattern.dart';
import 'package:mineral/src/api/common/types/interaction_type.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/modal/contexts/guild_modal_context.dart';
import 'package:mineral/src/domains/components/modal/contexts/private_modal_context.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ModalInteractionCreatePacket implements ListenablePacket {
  @override
  PacketType get packetType => PacketType.interactionCreate;

  final LoggerContract _logger;
  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;
  final InteractiveComponentManagerContract _interactiveComponentManager;
  final EntityContext _entityContext;

  ModalInteractionCreatePacket({
    required LoggerContract logger,
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
    required InteractiveComponentManagerContract interactiveComponent,
    required EntityContext entityContext,
  }) : _logger = logger,
       _marshaller = marshaller,
       _dataStore = dataStore,
       _interactiveComponentManager = interactiveComponent,
       _entityContext = entityContext;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final type = InteractionType.values.firstWhereOrNull(
      (e) => e.value == message.payload['type'],
    );

    final payload = message.payload as Map<String, dynamic>;
    if (type == InteractionType.modal) {
      final interactionContext = InteractionContextType.values.firstWhereOrNull(
        (element) => element.value == payload['context'],
      );

      final Map<String, dynamic> parameters = {};
      final data = payload['data'] as Map<String, dynamic>;
      final components = List.from(data['components'] as Iterable<dynamic>);
      final resolved = data['resolved'];
      final interaction = InteractionPayload(_marshaller, _dataStore, payload);
      final guildId = interaction.guildId;
      for (final row in components) {
        final rowMap = row as Map<String, dynamic>;
        if (rowMap['component'] == null) {
          continue;
        }
        final component = rowMap['component'] as Map<String, dynamic>;
        final customId = component['custom_id'] as String;

        if (component['type'] == ComponentType.radioGroup.value) {
          parameters[customId] = component['value'] as String?;
        } else if (component['type'] == ComponentType.checkboxGroup.value) {
          parameters[customId] = List<String>.from(
            component['values'] as Iterable<dynamic>? ?? [],
          );
        } else if (component['type'] == ComponentType.checkbox.value) {
          parameters[customId] = component['value'] == true;
        } else if (component['type'] == ComponentType.colorPicker.value) {
          final value = component['value'];
          parameters[customId] = value is int ? Color.of(value) : null;
        } else if (component['type'] == ComponentType.fileUpload.value) {
          parameters[customId] = _resolveFiles(
            resolved,
            component['values'] as Iterable<dynamic>? ?? const [],
          );
        } else if (component.containsKey('values') ||
            ComponentType.selectMenus.any(
              (e) => e.value == component['type'],
            )) {
          // Detect type by customId naming convention (user_select, role_select, channel_select)
          final values = List<String>.from(
            component['values'] as Iterable<dynamic>? ?? [],
          );
          if (customId.contains('user_select')) {
            // Resolve User instances
            if (guildId != null) {
              // Resolve to Members in guild context (match native select behavior)
              parameters[customId] = await Future.wait(
                values.map((id) => interaction.resolveMember(guildId, id)),
              );
            } else {
              parameters[customId] = await Future.wait(
                values.map(interaction.resolveUser),
              );
            }
          } else if (customId.contains('role_select')) {
            parameters[customId] = await Future.wait(
              values.map((id) => interaction.resolveRole(guildId!, id)),
            );
          } else if (customId.contains('mentionable_select')) {
            final List<dynamic> mentionables = [];
            final resolvedMap = resolved as Map<String, dynamic>?;
            for (final id in values) {
              final isUser =
                  resolvedMap != null &&
                  resolvedMap['users'] != null &&
                  (resolvedMap['users'] as Map<String, dynamic>)[id] != null;
              final isRole =
                  resolvedMap != null &&
                  resolvedMap['roles'] != null &&
                  (resolvedMap['roles'] as Map<String, dynamic>)[id] != null;

              if (isUser) {
                if (guildId != null) {
                  final member = await interaction.resolveMember(guildId, id);
                  if (member != null) {
                    mentionables.add(member);
                  }
                } else {
                  final user = await interaction.resolveUser(id);
                  if (user != null) {
                    mentionables.add(user);
                  }
                }
              } else if (isRole && guildId != null) {
                final role = await interaction.resolveRole(guildId, id);
                if (role != null) {
                  mentionables.add(role);
                }
              }
            }
            parameters[customId] = mentionables;
          } else if (customId.contains('channel_select')) {
            // Resolve Channel instances
            parameters[customId] = await Future.wait(
              values.map((id) => _dataStore.channel.get(id, false)),
            );
          } else {
            // Default: just pass IDs
            parameters[customId] = values;
          }
        } else {
          parameters[customId] = component['value']?.toString() ?? '';
        }
      }

      final event = switch (interactionContext) {
        InteractionContextType.guild => Event.guildModalSubmit,
        InteractionContextType.botDm ||
        InteractionContextType.privateChannel => Event.privateModalSubmit,
        _ => null,
      };

      final ctx = await switch (interactionContext) {
        InteractionContextType.guild => GuildModalContext.fromMap(
          _marshaller,
          _dataStore,
          _entityContext,
          payload,
        ),
        InteractionContextType.botDm || InteractionContextType.privateChannel =>
          PrivateModalContext.fromMap(_marshaller, _entityContext, payload),
        _ => null,
      };

      if ([event, ctx].contains(null)) {
        _logger.warn(
          'Interaction context ${message.payload['context']} not found',
        );
        return;
      }

      final Map<String, dynamic> submitted =
          parameters.values.every((value) => value is String)
          ? Map<String, String>.from(parameters)
          : parameters;

      // dispatch type varies at runtime
      dispatch(
        event: event!,
        payload: (ctx: ctx, data: submitted),
        constraint: (String? customId) => switch (customId) {
          final String value => CustomIdPattern(value).matches(ctx!.customId),
          _ => true,
        },
      );

      await _interactiveComponentManager.dispatch(ctx!.customId, [
        ctx,
        submitted,
      ]);
    }
  }

  List<Attachment> _resolveFiles(Object? resolved, Iterable<dynamic> ids) {
    final attachments = resolved is Map<String, dynamic>
        ? resolved['attachments']
        : null;
    final files = <Attachment>[];
    for (final id in ids) {
      final raw = attachments is Map<String, dynamic>
          ? attachments['$id']
          : null;
      if (raw is! Map<String, dynamic>) {
        _logger.warn('Uploaded file "$id" is missing from the resolved data');
        continue;
      }
      files.add(Attachment.fromJson(raw));
    }
    return files;
  }
}
