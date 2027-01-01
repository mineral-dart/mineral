import 'dart:io';

import 'package:collection/collection.dart';
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/components/selects/select_context_base.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class SelectInteractionCreatePacket implements ListenablePacket {
  @override
  PacketType get packetType => PacketType.interactionCreate;

  final LoggerContract _logger;
  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;
  final InteractiveComponentManagerContract _interactiveComponentManager;
  final EntityContext _entityContext;

  SelectInteractionCreatePacket({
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
    final payload = message.payload as Map<String, dynamic>;
    final data = payload['data'] as Map<String, dynamic>;
    final type = InteractionType.values.firstWhereOrNull(
      (e) => e.value == payload['type'],
    );

    final componentType = ComponentType.values.firstWhereOrNull(
      (e) => e.value == data['component_type'],
    );

    if (type == InteractionType.messageComponent &&
        ComponentType.selectMenus.contains(componentType)) {
      final selectMenuType = ComponentType.values.firstWhereOrNull(
        (e) => e.value == data['component_type'],
      );

      final guildId = Snowflake.nullable(payload['guild_id'] as String?);
      final SelectContext ctx = await switch (guildId) {
        String() =>
          GuildSelectContext.fromMap(_dataStore, _entityContext, payload)
              as Future<SelectContext>,
        _ =>
          PrivateSelectContext.fromMap(
                _marshaller,
                _dataStore,
                _entityContext,
                payload,
              )
              as Future<SelectContext>,
      };

      switch (selectMenuType) {
        case ComponentType.channelSelectMenu:
          await _dispatchChannelSelectMenu(ctx, payload, dispatch);
        case ComponentType.roleSelectMenu:
          await _dispatchRoleSelectMenu(ctx, payload, dispatch);
        case ComponentType.userSelectMenu:
          await _dispatchUserSelectMenu(ctx, payload, dispatch);
        case ComponentType.mentionableSelectMenu:
          await _dispatchMentionableSelectMenu(ctx, payload, dispatch);
        case ComponentType.textSelectMenu:
          await _dispatchTextSelectMenu(ctx, payload, dispatch);
        default:
          _logger.warn('Select menu type $selectMenuType not found');
      }
    }
  }

  bool Function(String?) _constraint(SelectContext ctx) =>
      (String? customId) =>
          customId == null || CustomIdPattern(customId).matches(ctx.customId);

  /// Gives the choice to the handler that waits for it, else publishes the
  /// event with [emit], then calls the registered menu.
  Future<void> _deliver(
    SelectContext ctx,
    List<dynamic> values,
    void Function()? emit,
  ) async {
    final waits = _entityContext.runtimeState.waits;
    if (ctx is SelectContextBase &&
        waits.resolve<ReceivedSelect>((ctx: ctx, values: values))) {
      return;
    }

    emit?.call();
    await _interactiveComponentManager.dispatch(ctx.customId, [ctx, values]);
  }

  Future<void> _dispatchChannelSelectMenu(
    SelectContext ctx,
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final guildId = payload['guild_id'] as String?;
    final data = payload['data'] as Map<String, dynamic>;
    final resolved = data['resolved'] as Map<String, dynamic>;
    final channels = guildId == null
        ? const <GuildChannel>[]
        : await _pickedChannels(
            guildId,
            (resolved['channels'] as Map<String, dynamic>).keys,
          );

    await _deliver(
      ctx,
      channels,
      () => switch (ctx) {
        GuildSelectContext() => dispatch<GuildChannelSelectArgs>(
          event: Event.guildChannelSelect,
          payload: (ctx: ctx, channels: channels),
          constraint: _constraint(ctx),
        ),
        PrivateSelectContext() => _logger.trace(
          'Channel select ${ctx.customId} in a DM: no private channel select '
          'event exists, skipping dispatch',
        ),
        _ => _logger.warn('Select context $ctx not found'),
      },
    );
  }

  Future<List<GuildChannel>> _pickedChannels(
    String guildId,
    Iterable<String> ids,
  ) async {
    late final guildChannels = _dataStore.channel.fetch(guildId, false);

    // Discord refuses to give a channel the bot cannot view, but the list of
    // the guild has it.
    Future<Channel?> resolve(String id) async {
      try {
        return await _dataStore.channel.get(id, false).nullIfNotFound();
      } on HttpStatusException catch (e) {
        if (e.statusCode != HttpStatus.forbidden) {
          rethrow;
        }
        return (await guildChannels)[Snowflake(id)];
      }
    }

    final channels = await Future.wait(ids.map(resolve));
    return channels.whereType<GuildChannel>().toList();
  }

  Future<void> _dispatchRoleSelectMenu(
    SelectContext ctx,
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final interaction = InteractionPayload(_marshaller, _dataStore, payload);
    final guildId = payload['guild_id'] as String;
    final data = payload['data'] as Map<String, dynamic>;
    final resolvedData = data['resolved'] as Map<String, dynamic>;
    final roleIds = (resolvedData['roles'] as Map<String, dynamic>).keys;

    final resolvedRoles = await Future.wait(
      roleIds.map((id) => interaction.resolveRole(guildId, id)),
    );

    await _deliver(
      ctx,
      resolvedRoles,
      () => dispatch<GuildRoleSelectArgs>(
        event: Event.guildRoleSelect,
        payload: (
          ctx: ctx as GuildSelectContext,
          roles: resolvedRoles.whereType<Role>().toList(),
        ),
        constraint: _constraint(ctx),
      ),
    );
  }

  Future<void> _dispatchUserSelectMenu(
    SelectContext ctx,
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final data = payload['data'] as Map<String, dynamic>;
    final resolvedData = data['resolved'] as Map<String, dynamic>;
    final userIds = (resolvedData['users'] as Map<String, dynamic>).keys;
    final interaction = InteractionPayload(_marshaller, _dataStore, payload);

    final event = switch (ctx) {
      GuildSelectContext() => Event.guildMemberSelect,
      PrivateSelectContext() => Event.privateUserSelect,
      _ => null,
    };

    if (event == null) {
      _logger.warn('Select context $ctx not found');
      return;
    }

    final resolvedResource = await switch (ctx) {
      GuildSelectContext() => Future.wait(
        userIds.map(
          (id) => interaction.resolveMember(payload['guild_id'] as String, id),
        ),
      ),
      PrivateSelectContext() => Future.wait(
        userIds.map(interaction.resolveUser),
      ),
      _ => Future.value([]),
    };

    await _deliver(
      ctx,
      resolvedResource,
      () => switch (ctx) {
        GuildSelectContext() => dispatch(
          event: event,
          payload: (
            ctx: ctx,
            members: resolvedResource.whereType<Member>().toList(),
          ),
          constraint: _constraint(ctx),
        ),
        PrivateSelectContext() => dispatch(
          event: event,
          payload: (
            ctx: ctx,
            users: resolvedResource.whereType<User>().toList(),
          ),
          constraint: _constraint(ctx),
        ),
        _ => null,
      },
    );
  }

  Future<void> _dispatchMentionableSelectMenu(
    SelectContext ctx,
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final data = payload['data'] as Map<String, dynamic>;
    final resolvedData = data['resolved'] as Map<String, dynamic>;
    final values = List<String>.from(
      data['values'] as Iterable<dynamic>? ?? [],
    );
    final guildId = payload['guild_id'] as String?;
    final interaction = InteractionPayload(_marshaller, _dataStore, payload);

    final List<dynamic> mentionables = [];
    for (final id in values) {
      final users = resolvedData['users'] as Map<String, dynamic>?;
      final roles = resolvedData['roles'] as Map<String, dynamic>?;
      if (users != null && users[id] != null) {
        final user = await interaction.resolveUser(id);
        if (user != null) {
          mentionables.add(user);
        }
      } else if (guildId != null && roles != null && roles[id] != null) {
        final role = await interaction.resolveRole(guildId, id);
        if (role != null) {
          mentionables.add(role);
        }
      }
    }

    await _deliver(
      ctx,
      mentionables,
      () => switch (ctx) {
        GuildSelectContext() => dispatch<GuildMentionableSelectArgs>(
          event: Event.guildMentionableSelect,
          payload: (ctx: ctx, mentionables: mentionables),
          constraint: _constraint(ctx),
        ),
        PrivateSelectContext() => dispatch<PrivateMentionableSelectArgs>(
          event: Event.privateMentionableSelect,
          payload: (ctx: ctx, mentionables: mentionables),
          constraint: _constraint(ctx),
        ),
        _ => _logger.warn('Select context $ctx not found'),
      },
    );
  }

  Future<void> _dispatchTextSelectMenu(
    SelectContext ctx,
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final List<String> resolvedText = List.from(
      (payload['data'] as Map<String, dynamic>)['values'] as Iterable<dynamic>,
    );

    await _deliver(
      ctx,
      resolvedText,
      () => switch (ctx) {
        GuildSelectContext() => dispatch<GuildTextSelectArgs>(
          event: Event.guildTextSelect,
          payload: (ctx: ctx, values: resolvedText),
          constraint: _constraint(ctx),
        ),
        PrivateSelectContext() => dispatch<PrivateTextSelectArgs>(
          event: Event.privateTextSelect,
          payload: (ctx: ctx, values: resolvedText),
          constraint: _constraint(ctx),
        ),
        _ => _logger.warn('Select context $ctx not found'),
      },
    );
  }
}
