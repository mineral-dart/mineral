import 'package:collection/collection.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/attachment.dart';
import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/components/component.dart';
import 'package:mineral/src/api/common/components/custom_id_pattern.dart';
import 'package:mineral/src/api/common/types/interaction_type.dart';
import 'package:mineral/src/api/guild/role.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/modal/contexts/guild_modal_context.dart';
import 'package:mineral/src/domains/components/modal/contexts/private_modal_context.dart';
import 'package:mineral/src/domains/components/modal/modal_context.dart';
import 'package:mineral/src/domains/components/modal/modal_values.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ModalInteractionCreatePacket({
  required final LoggerContract _logger,
  required final MarshallerContract _marshaller,
  required final DataStoreContract _dataStore,
  required InteractiveComponentManagerContract interactiveComponent,
  required final EntityContext _entityContext,
}) implements ListenablePacket {
  @override
  PacketType get packetType => .interactionCreate;

  final InteractiveComponentManagerContract _interactiveComponentManager =
      interactiveComponent;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final type = InteractionType.values.firstWhereOrNull(
      (e) => e.value == message.payload['type'],
    );

    final payload = message.payload as Map<String, dynamic>;
    if (type == .modal) {
      final interactionContext = InteractionContextType.values.firstWhereOrNull(
        (element) => element.value == payload['context'],
      );

      final data = payload['data'] as Map<String, dynamic>;
      final submitted = ModalValues(
        await _parameters(
          data,
          InteractionPayload(_marshaller, _dataStore, payload),
        ),
      );

      final inGuild = switch (interactionContext) {
        .guild => true,
        .botDm || .privateChannel => false,
        _ => payload['guild_id'] != null,
      };

      final event = inGuild ? Event.guildModalSubmit : Event.privateModalSubmit;
      final ModalContext ctx = await (inGuild
          ? GuildModalContext.fromMap(
              _marshaller,
              _dataStore,
              _entityContext,
              payload,
            )
          : PrivateModalContext.fromMap(_marshaller, _entityContext, payload));

      // dispatch type varies at runtime
      dispatch(
        event: event,
        payload: (ctx: ctx, data: submitted),
        constraint: (String? customId) => switch (customId) {
          final String value => CustomIdPattern(value).matches(ctx.customId),
          _ => true,
        },
      );

      await _interactiveComponentManager.dispatch(ctx.customId, [
        ctx,
        submitted,
      ]);
    }
  }

  Future<Map<String, dynamic>> _parameters(
    Map<String, dynamic> data,
    InteractionPayload interaction,
  ) async {
    final parameters = <String, dynamic>{};
    final resolved = data['resolved'];
    for (final row in data['components'] as Iterable<dynamic>) {
      final component = (row as Map<String, dynamic>)['component'];
      if (component is! Map<String, dynamic>) {
        continue;
      }
      parameters[component['custom_id'] as String] = await _value(
        component,
        resolved,
        interaction,
      );
    }
    return parameters;
  }

  Future<Object?> _value(
    Map<String, dynamic> component,
    Object? resolved,
    InteractionPayload interaction,
  ) async {
    final type = component['type'];
    if (type == ComponentType.radioGroup.value) {
      return component['value'] as String?;
    }
    if (type == ComponentType.checkboxGroup.value) {
      return List<String>.from(component['values'] as Iterable<dynamic>? ?? []);
    }
    if (type == ComponentType.checkbox.value) {
      return component['value'] == true;
    }
    if (type == ComponentType.colorPicker.value) {
      final value = component['value'];
      return value is int ? Color.of(value) : null;
    }
    if (type == ComponentType.fileUpload.value) {
      return _resolveFiles(
        resolved,
        component['values'] as Iterable<dynamic>? ?? const [],
      );
    }

    final selectType = _selectType(component);
    if (selectType == null) {
      return component['value']?.toString() ?? '';
    }
    return _selectValues(
      selectType,
      List<String>.from(component['values'] as Iterable<dynamic>? ?? []),
      resolved,
      interaction,
    );
  }

  ComponentType? _selectType(Map<String, dynamic> component) {
    final type = ComponentType.selectMenus.firstWhereOrNull(
      (e) => e.value == component['type'],
    );
    if (type != null) {
      return type;
    }
    if (!component.containsKey('values')) {
      return null;
    }
    if (component['type'] != null) {
      return .textSelectMenu;
    }

    final customId = component['custom_id'] as String;
    return switch (customId) {
      _ when customId.contains('user_select') => .userSelectMenu,
      _ when customId.contains('role_select') => .roleSelectMenu,
      _ when customId.contains('mentionable_select') => .mentionableSelectMenu,
      _ when customId.contains('channel_select') => .channelSelectMenu,
      _ => .textSelectMenu,
    };
  }

  Future<Object> _selectValues(
    ComponentType type,
    List<String> values,
    Object? resolved,
    InteractionPayload interaction,
  ) {
    final guildId = interaction.guildId;
    return switch (type) {
      .userSelectMenu => _users(values, guildId, interaction),
      .roleSelectMenu => _found(
        guildId == null
            ? const <Future<Role?>>[]
            : values.map((id) => interaction.resolveRole(guildId, id)),
      ),
      .mentionableSelectMenu => _mentionables(
        values,
        resolved,
        guildId,
        interaction,
      ),
      .channelSelectMenu => _found(
        values.map((id) => _dataStore.channel.get(id)),
      ),
      _ => Future.value(values),
    };
  }

  Future<List<T>> _found<T extends Object>(Iterable<Future<T?>> reads) async =>
      (await Future.wait(reads)).nonNulls.toList();

  Future<Object> _users(
    List<String> values,
    String? guildId,
    InteractionPayload interaction,
  ) {
    if (guildId == null) {
      return _found(values.map(interaction.resolveUser));
    }
    return _found(values.map((id) => interaction.resolveMember(guildId, id)));
  }

  Future<List<dynamic>> _mentionables(
    List<String> values,
    Object? resolved,
    String? guildId,
    InteractionPayload interaction,
  ) async {
    final users = resolved is Map<String, dynamic>
        ? resolved['users'] as Map<String, dynamic>?
        : null;
    final roles = resolved is Map<String, dynamic>
        ? resolved['roles'] as Map<String, dynamic>?
        : null;
    final mentionables = <dynamic>[];
    for (final id in values) {
      final mentionable = switch (id) {
        _ when users?[id] != null =>
          guildId != null
              ? await interaction.resolveMember(guildId, id)
              : await interaction.resolveUser(id),
        _ when roles?[id] != null && guildId != null =>
          await interaction.resolveRole(guildId, id),
        _ => null,
      };
      if (mentionable != null) {
        mentionables.add(mentionable);
      }
    }
    return mentionables;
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
