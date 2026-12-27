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

  final LoggerContract _logger;
  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;
  final InteractiveComponentManagerContract _interactiveComponentManager;
  final EntityContext _ctx;

  ButtonInteractionCreatePacket({
    required LoggerContract logger,
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
    required InteractiveComponentManagerContract interactiveComponent,
    required EntityContext ctx,
  }) : _logger = logger,
       _marshaller = marshaller,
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
        componentType == ComponentType.button) {
      if (_ctx.runtimeState.confirmations.resolve(payload)) {
        return;
      }

      final guildId = Snowflake.nullable(
        (payload['guild'] as Map<String, dynamic>?)?['id'] as String?,
      );

      final type = ComponentType.values.firstWhereOrNull(
        (e) =>
            e.value ==
            (payload['data'] as Map<String, dynamic>)['component_type'],
      );

      if (type == null) {
        _logger.warn(
          'Component type ${(payload['data'] as Map<String, dynamic>)['component_type']} not found',
        );
        return;
      }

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
    final type = _resolveButtonType(payload);
    if (type == null) {
      return;
    }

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
    final type = _resolveButtonType(payload);
    if (type == null) {
      return;
    }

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

  /// Resolves the [ButtonType] of the button that was clicked, or logs a
  /// warning and returns null if it cannot be found. Shared by the guild and
  /// private paths so the lookup can only drift in one place.
  ButtonType? _resolveButtonType(Map<String, dynamic> payload) {
    final customId =
        (payload['data'] as Map<String, dynamic>)['custom_id'] as String;
    final targetButton = findButtonByCustomId(payload, customId);
    final type = ButtonType.values.firstWhereOrNull(
      (e) => e.value == targetButton?['type'],
    );

    if (type == null) {
      _logger.warn('Button "$customId" not found in its message');
    }
    return type;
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
    dispatch<({TCtx ctx})>(
      event: event,
      payload: (ctx: ctx),
      constraint: (String? customId) =>
          customId == null || CustomIdPattern(customId).matches(ctx.customId),
    );

    await _interactiveComponentManager.dispatch(ctx.customId, [ctx]);
  }

  Map<String, dynamic>? findButtonByCustomId(
    Map<String, dynamic> payload,
    String customId,
  ) {
    final components = payload['message']['components'] as List<dynamic>?;
    if (components == null) {
      return null;
    }

    return _searchComponents(components, customId);
  }

  Map<String, dynamic>? _searchComponents(
    List<dynamic> components,
    String customId,
  ) {
    for (final component in components) {
      if (component is! Map<String, dynamic>) {
        continue;
      }
      if (component['custom_id'] == customId) {
        return component;
      }

      final accessory = component['accessory'];
      if (accessory is Map<String, dynamic>) {
        final found = _searchComponents([accessory], customId);
        if (found != null) {
          return found;
        }
      }

      final children = component['components'];
      if (children is List<dynamic>) {
        final found = _searchComponents(children, customId);
        if (found != null) {
          return found;
        }
      }
    }
    return null;
  }
}
