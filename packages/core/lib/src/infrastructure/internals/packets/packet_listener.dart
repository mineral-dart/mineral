import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/services/packets/packet_dispatcher.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/automoderation_rule_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/automoderation_rule_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/automoderation_rule_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/channel_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/channel_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/channel_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_ban_add_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_ban_remove_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_emojis_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_member_add_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_member_remove_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_member_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_role_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_role_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_role_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_scheduled_event_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_scheduled_event_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_scheduled_event_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_stickers_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/invite_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/message_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/message_delete_bulk_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/message_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/message_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_list_sync_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/user_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/voice_state_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/application_command_permissions_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/automoderation_action_execution_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/automoderation_rule_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/automoderation_rule_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/automoderation_rule_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_info_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_pins_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/entitlement_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/entitlement_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/entitlement_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_audit_log_entry_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_ban_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_ban_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_emojis_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_integrations_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_member_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_member_chunk_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_member_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_member_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_role_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_role_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_role_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_scheduled_event_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_scheduled_event_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_scheduled_event_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_scheduled_event_user_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_scheduled_event_user_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_soundboard_sound_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_soundboard_sound_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_soundboard_sound_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_soundboard_sounds_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_stickers_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/integration_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/integration_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/integration_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/button_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/command_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/modal_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/select_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/invite_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/invite_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_delete_bulk_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_poll_vote_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_poll_vote_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_reaction_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_reaction_remove_all_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_reaction_remove_emoji_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_reaction_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/message_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/presence_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/ready_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/soundboard_sounds_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/stage_instance_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/stage_instance_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/stage_instance_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/subscription_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/subscription_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/subscription_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_list_sync_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_member_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_members_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/typing_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/user_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_channel_effect_send_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_channel_start_time_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_channel_status_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_state_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/webhooks_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_dispatcher.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_queue.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class PacketListener implements PacketListenerContract {
  @override
  late final PacketDispatcherContract dispatcher;

  // `kernel` is the only field kept as a settable late field because of a
  // genuine construction cycle: Kernel receives PacketListener as a required
  // argument, so the kernel cannot be available when PacketListener is
  // constructed. Every other dependency is available before Kernel is built
  // and is therefore passed as a required constructor parameter.
  late Kernel kernel;

  final MarshallerContract marshaller;
  final DataStoreContract dataStore;
  final InteractiveComponentManagerContract interactiveComponent;
  final CommandInteractionManagerContract commandManager;
  final EntityContext entityContext;
  final RuntimeState runtimeState;
  final CacheConfig? cacheConfig;

  /// `false` in the processes that do not have shard 0.
  final bool registersGlobalCommands;

  late final PacketQueue _queue = PacketQueue(logger: marshaller.logger);

  PacketListener({
    required this.marshaller,
    required this.dataStore,
    required this.interactiveComponent,
    required this.commandManager,
    required this.entityContext,
    required this.runtimeState,
    this.cacheConfig,
    this.registersGlobalCommands = true,
  });

  void subscribe(ListenablePacket packet) {
    dispatcher.listen(
      packet.packetType,
      (message, dispatch) =>
          _inOrder(packet, message, () => _route(packet, message, dispatch)),
    );
  }

  /// Keeps the packets of a guild, or of a direct message channel, in order,
  /// so that none of them reads or writes the cache before an older one is
  /// done.
  ///
  /// Only the packets that write to the cache hold the next ones. Interactions
  /// never wait: they must be answered within three seconds.
  FutureOr<void> _inOrder(
    ListenablePacket packet,
    ShardMessage message,
    FutureOr<void> Function() handle,
  ) {
    final key = _orderKey(packet.packetType, message.payload);
    if (key == null || marshaller.cache == null) {
      return handle();
    }

    return _queue.run(
      key,
      handle,
      holds:
          packet is CachedEventPacket ||
          packet.packetType == PacketType.guildCreate ||
          packet.packetType == PacketType.guildMemberChunk,
    );
  }

  String? _orderKey(PacketType type, Object? payload) {
    if (payload is! Map || type == PacketType.interactionCreate) {
      return null;
    }

    final guildId = switch (type) {
      PacketType.guildCreate ||
      PacketType.guildUpdate ||
      PacketType.guildDelete => payload['id'],
      _ => payload['guild_id'],
    };
    if (guildId != null) {
      return 'guild $guildId';
    }

    final channelId = payload['channel_id'];
    return channelId == null ? null : 'channel $channelId';
  }

  FutureOr<void> _route(
    ListenablePacket packet,
    ShardMessage message,
    DispatchEvent dispatch,
  ) {
    if (packet is! EventPacket ||
        packet.events.any(kernel.eventListener.dispatcher.hasListener) ||
        packet.packetType == PacketType.messageCreate &&
            runtimeState.waits.expectsMessage) {
      return packet.listen(message, dispatch);
    }

    if (packet is CachedEventPacket &&
        (packet.keepsState || marshaller.cache != null)) {
      return packet.updateCache(message);
    }
  }

  @override
  void dispose() {
    _queue.dispose();
    dispatcher.dispose();
  }

  void init() {
    dispatcher = PacketDispatcher(kernel);
    final logger = kernel.logger;
    final wss = kernel.wss;
    final m = marshaller;
    final ds = dataStore;
    final ic = interactiveComponent;
    final cm = commandManager;

    subscribe(
      ReadyPacket(
        marshaller: m,
        commandManager: cm,
        wss: wss,
        runtimeState: runtimeState,
        entityContext: entityContext,
        cacheConfig: cacheConfig,
        registersGlobalCommands: registersGlobalCommands,
      ),
    );
    subscribe(
      CachedEventPacket(
        MessageCreateCacheListener(marshaller: m),
        MessageCreatePacket(marshaller: m, waits: runtimeState.waits),
      ),
    );
    subscribe(
      CachedEventPacket(
        MessageUpdateCacheListener(marshaller: m),
        MessageUpdatePacket(marshaller: m),
      ),
    );
    subscribe(
      GuildCreatePacket(
        marshaller: m,
        commandManager: cm,
        runtimeState: runtimeState,
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildUpdateCacheListener(marshaller: m),
        GuildUpdatePacket(marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildDeleteCacheListener(marshaller: m),
        GuildDeletePacket(marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        UserUpdateCacheListener(marshaller: m),
        UserUpdatePacket(marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        ChannelCreateCacheListener(marshaller: m),
        ChannelCreatePacket(logger: logger, marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        ChannelUpdateCacheListener(marshaller: m),
        ChannelUpdatePacket(logger: logger, marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        ChannelDeleteCacheListener(marshaller: m),
        ChannelDeletePacket(marshaller: m),
      ),
    );
    subscribe(ChannelPinsUpdatePacket(logger: logger, dataStore: ds));
    subscribe(WebhooksUpdatePacket(dataStore: ds));
    subscribe(
      CachedEventPacket(
        GuildMemberAddCacheListener(marshaller: m),
        GuildMemberAddPacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildMemberRemoveCacheListener(marshaller: m),
        GuildMemberRemovePacket(dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildMemberUpdateCacheListener(marshaller: m),
        GuildMemberUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildRoleCreateCacheListener(marshaller: m),
        GuildRoleCreatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildRoleUpdateCacheListener(marshaller: m),
        GuildRoleUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildRoleDeleteCacheListener(marshaller: m),
        GuildRoleDeletePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(GuildMemberChunkPacket(marshaller: m, dataStore: ds, wss: wss));
    subscribe(PresenceUpdatePacket(dataStore: ds));
    subscribe(
      CachedEventPacket(
        GuildBanAddCacheListener(marshaller: m),
        GuildBanAddPacket(dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildBanRemoveCacheListener(marshaller: m),
        GuildBanRemovePacket(dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildEmojisUpdateCacheListener(marshaller: m),
        GuildEmojisUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildStickersUpdateCacheListener(marshaller: m),
        GuildStickersUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      GuildAuditLogEntryCreatePacket(logger: logger, ctx: entityContext),
    );

    subscribe(
      CachedEventPacket(
        MessageDeleteCacheListener(marshaller: m),
        MessageDeletePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        MessageDeleteBulkCacheListener(marshaller: m),
        MessageDeleteBulkPacket(marshaller: m, dataStore: ds),
      ),
    );

    subscribe(MessageReactionAddPacket(marshaller: m));
    subscribe(MessageReactionRemovePacket(marshaller: m));
    subscribe(MessageReactionRemoveAllPacket(dataStore: ds));
    subscribe(MessageReactionRemoveEmojiPacket(dataStore: ds));

    subscribe(
      ButtonInteractionCreatePacket(
        marshaller: m,
        dataStore: ds,
        interactiveComponent: ic,
        ctx: entityContext,
      ),
    );
    subscribe(CommandInteractionCreatePacket(commandManager: cm));
    subscribe(
      SelectInteractionCreatePacket(
        logger: logger,
        marshaller: m,
        dataStore: ds,
        interactiveComponent: ic,
        entityContext: entityContext,
      ),
    );
    subscribe(
      ModalInteractionCreatePacket(
        logger: logger,
        marshaller: m,
        dataStore: ds,
        interactiveComponent: ic,
        entityContext: entityContext,
      ),
    );

    subscribe(
      CachedEventPacket(
        ThreadCreateCacheListener(marshaller: m),
        ThreadCreatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        ThreadUpdateCacheListener(marshaller: m),
        ThreadUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        ThreadDeleteCacheListener(marshaller: m),
        ThreadDeletePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(ThreadMembersUpdatePacket(logger: logger, dataStore: ds));
    subscribe(
      CachedEventPacket(
        ThreadListSyncCacheListener(marshaller: m),
        ThreadListSyncPacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(ThreadMemberUpdatePacket(logger: logger, dataStore: ds));

    subscribe(
      CachedEventPacket(
        VoiceStateUpdateCacheListener(marshaller: m),
        VoiceStateUpdatePacket(marshaller: m),
      ),
    );
    subscribe(VoiceChannelEffectSendPacket(dataStore: ds));

    subscribe(
      CachedEventPacket(
        InviteCreateCacheListener(marshaller: m),
        InviteCreatePacket(marshaller: m),
      ),
    );
    subscribe(InviteDeletePacket(dataStore: ds));
    subscribe(TypingPacket(ctx: entityContext));

    subscribe(MessagePollVoteAddPacket(dataStore: ds));
    subscribe(MessagePollVoteRemovePacket(dataStore: ds));

    subscribe(ApplicationCommandPermissionsUpdatePacket(dataStore: ds));

    subscribe(GuildIntegrationsUpdatePacket(dataStore: ds));
    subscribe(IntegrationCreatePacket(dataStore: ds));
    subscribe(IntegrationUpdatePacket(dataStore: ds));
    subscribe(IntegrationDeletePacket(dataStore: ds));

    subscribe(
      CachedEventPacket(
        AutomoderationRuleCreateCacheListener(marshaller: m),
        AutomoderationRuleCreatePacket(marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        AutoModerationRuleUpdateCacheListener(marshaller: m),
        AutoModerationRuleUpdatePacket(marshaller: m),
      ),
    );
    subscribe(
      CachedEventPacket(
        AutomoderationRuleDeleteCacheListener(marshaller: m),
        AutomoderationRuleDeletePacket(marshaller: m),
      ),
    );
    subscribe(AutomoderationActionExecutionPacket(dataStore: ds));

    subscribe(
      CachedEventPacket(
        GuildScheduledEventCreateCacheListener(marshaller: m),
        GuildScheduledEventCreatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildScheduledEventUpdateCacheListener(marshaller: m),
        GuildScheduledEventUpdatePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(
      CachedEventPacket(
        GuildScheduledEventDeleteCacheListener(marshaller: m),
        GuildScheduledEventDeletePacket(marshaller: m, dataStore: ds),
      ),
    );
    subscribe(GuildScheduledEventUserAddPacket(dataStore: ds));
    subscribe(GuildScheduledEventUserRemovePacket(dataStore: ds));

    subscribe(StageInstanceCreatePacket(dataStore: ds));
    subscribe(StageInstanceUpdatePacket(dataStore: ds));
    subscribe(StageInstanceDeletePacket(dataStore: ds));

    subscribe(EntitlementCreatePacket());
    subscribe(EntitlementUpdatePacket());
    subscribe(EntitlementDeletePacket());
    subscribe(SubscriptionCreatePacket());
    subscribe(SubscriptionUpdatePacket());
    subscribe(SubscriptionDeletePacket());

    subscribe(GuildSoundboardSoundCreatePacket(dataStore: ds));
    subscribe(GuildSoundboardSoundUpdatePacket(dataStore: ds));
    subscribe(GuildSoundboardSoundDeletePacket(dataStore: ds));
    subscribe(GuildSoundboardSoundsUpdatePacket(dataStore: ds));
    subscribe(SoundboardSoundsPacket(dataStore: ds));

    subscribe(VoiceChannelStatusUpdatePacket(dataStore: ds, logger: logger));
    subscribe(VoiceChannelStartTimeUpdatePacket(dataStore: ds, logger: logger));
    subscribe(ChannelInfoPacket(dataStore: ds, logger: logger));
  }
}
