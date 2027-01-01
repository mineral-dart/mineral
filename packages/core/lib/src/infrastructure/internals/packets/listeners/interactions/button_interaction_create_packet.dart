import 'package:collection/collection.dart';
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ButtonInteractionCreatePacket implements ListenablePacket {
  @override
  PacketType get packetType => PacketType.interactionCreate;

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;
  final InteractiveComponentManagerContract _interactiveComponentManager;
  final EntityContext _ctx;

  ButtonInteractionCreatePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
    required InteractiveComponentManagerContract interactiveComponent,
    required EntityContext ctx,
  }) : _marshaller = marshaller,
       _dataStore = dataStore,
       _interactiveComponentManager = interactiveComponent,
       _ctx = ctx;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final type = InteractionType.values.firstWhereOrNull(
      (e) => e.value == message.payload['type'],
    );

    final componentType = ComponentType.values.firstWhereOrNull(
      (e) => e.value == message.payload['data']['component_type'],
    );

    final payload = message.payload as Map<String, dynamic>;
    if (type == InteractionType.messageComponent &&
        (componentType == ComponentType.button ||
            componentType == ComponentType.menuActionItem)) {
      if (_ctx.runtimeState.confirmations.resolve(payload)) {
        return;
      }

      final guildId = Snowflake.nullable(
        (payload['guild'] as Map<String, dynamic>?)?['id'] as String? ??
            payload['guild_id'] as String?,
      );

      return switch (guildId) {
        String() => _handleServerButton(payload, dispatch),
        _ => _handlePrivateButton(payload, dispatch),
      };
    }
  }

  Future<void> _handleServerButton(
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final member = await InteractionPayload(
      _marshaller,
      _dataStore,
      payload,
    ).member;

    final ctx = GuildButtonContext(
      ctx: _ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      token: payload['token'] as String,
      customId:
          (payload['data'] as Map<String, dynamic>)['custom_id'] as String,
      channelId: Snowflake.parse(
        (payload['message'] as Map<String, dynamic>)['channel_id'],
      ),
      messageId: Snowflake.parse(
        (payload['message'] as Map<String, dynamic>)['id'],
      ),
      member: member!,
    );

    await _dispatchButtonClick(
      ctx: ctx,
      event: Event.guildButtonClick,
      dispatch: dispatch,
    );
  }

  Future<void> _handlePrivateButton(
    Map<String, dynamic> payload,
    DispatchEvent dispatch,
  ) async {
    final ctx = PrivateButtonContext(
      ctx: _ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      token: payload['token'] as String,
      customId:
          (payload['data'] as Map<String, dynamic>)['custom_id'] as String,
      authorId: Snowflake.parse(
        (payload['user'] as Map<String, dynamic>)['id'],
      ),
      channelId: Snowflake.parse(payload['channel_id']),
      messageId: Snowflake.parse(
        (payload['message'] as Map<String, dynamic>)['id'],
      ),
    );

    await _dispatchButtonClick(
      ctx: ctx,
      event: Event.privateButtonClick,
      dispatch: dispatch,
    );
  }

  /// Dispatches the click [event] and notifies any registered
  /// [InteractiveButton] for [ctx]. Shared by the guild and private paths so
  /// a fix to one can no longer land without the other — this is exactly how
  /// the private path shipped without the component-manager dispatch call.
  Future<void> _dispatchButtonClick<TCtx extends ButtonContextBase>({
    required TCtx ctx,
    required Event event,
    required DispatchEvent dispatch,
  }) async {
    if (_ctx.runtimeState.waits.resolve<ButtonContextBase>(ctx)) {
      return;
    }

    dispatch<({TCtx ctx})>(
      event: event,
      payload: (ctx: ctx),
      constraint: (String? customId) =>
          customId == null || CustomIdPattern(customId).matches(ctx.customId),
    );

    await _interactiveComponentManager.dispatch(ctx.customId, [ctx]);
  }
}
