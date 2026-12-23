import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/services/packets/packet_dispatcher.dart';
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

  PacketListener({
    required this.marshaller,
    required this.dataStore,
    required this.interactiveComponent,
    required this.commandManager,
    required this.entityContext,
    required this.runtimeState,
    this.cacheConfig,
  });

  void subscribe(ListenablePacket packet) {
    dispatcher.listen(
      packet.packetType,
      (message, dispatch) => _route(packet, message, dispatch),
    );
  }

  FutureOr<void> _route(
    ListenablePacket packet,
    ShardMessage message,
    DispatchEvent dispatch,
  ) {
    if (packet is! EventPacket ||
        packet.events.any(kernel.eventListener.dispatcher.hasListener)) {
      return packet.listen(message, dispatch);
    }

    if (packet is CachedEventPacket && marshaller.cache != null) {
      return packet.updateCache(message);
    }
  }

  @override
  void dispose() {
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
      ),
    );
    subscribe(MessageCreatePacket(marshaller: m));
    subscribe(MessageUpdatePacket(marshaller: m));
    subscribe(
      GuildCreatePacket(
        marshaller: m,
        commandManager: cm,
        runtimeState: runtimeState,
      ),
    );
    subscribe(GuildUpdatePacket(marshaller: m));
    subscribe(GuildDeletePacket(marshaller: m));
    subscribe(UserUpdatePacket(marshaller: m));
    subscribe(ChannelCreatePacket(logger: logger, marshaller: m));
    subscribe(ChannelUpdatePacket(logger: logger, marshaller: m));
    subscribe(ChannelDeletePacket(marshaller: m));
    subscribe(ChannelPinsUpdatePacket(logger: logger, dataStore: ds));
    subscribe(WebhooksUpdatePacket(dataStore: ds));
    subscribe(GuildMemberAddPacket(marshaller: m, dataStore: ds));
    subscribe(GuildMemberRemovePacket(marshaller: m, dataStore: ds));
    subscribe(GuildMemberUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildRoleCreatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildRoleUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildRoleDeletePacket(marshaller: m, dataStore: ds));
    subscribe(GuildMemberChunkPacket(marshaller: m, dataStore: ds, wss: wss));
    subscribe(PresenceUpdatePacket(dataStore: ds));
    subscribe(GuildBanAddPacket(marshaller: m, dataStore: ds));
    subscribe(GuildBanRemovePacket(marshaller: m, dataStore: ds));
    subscribe(GuildEmojisUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildStickersUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(
      GuildAuditLogEntryCreatePacket(logger: logger, ctx: entityContext),
    );

    subscribe(MessageDeletePacket(marshaller: m, dataStore: ds));
    subscribe(MessageDeleteBulkPacket(marshaller: m, dataStore: ds));

    subscribe(MessageReactionAddPacket(marshaller: m));
    subscribe(MessageReactionRemovePacket(marshaller: m));
    subscribe(MessageReactionRemoveAllPacket(dataStore: ds));
    subscribe(MessageReactionRemoveEmojiPacket(dataStore: ds));

    subscribe(
      ButtonInteractionCreatePacket(
        logger: logger,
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

    subscribe(ThreadCreatePacket(marshaller: m, dataStore: ds));
    subscribe(ThreadUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(ThreadDeletePacket(marshaller: m, dataStore: ds));
    subscribe(ThreadMembersUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(ThreadListSyncPacket(marshaller: m, dataStore: ds));
    subscribe(ThreadMemberUpdatePacket(logger: logger, dataStore: ds));

    subscribe(VoiceStateUpdatePacket(marshaller: m));
    subscribe(VoiceChannelEffectSendPacket(dataStore: ds));

    subscribe(InviteCreatePacket(marshaller: m));
    subscribe(InviteDeletePacket(dataStore: ds));
    subscribe(TypingPacket(ctx: entityContext));

    subscribe(MessagePollVoteAddPacket(dataStore: ds));
    subscribe(MessagePollVoteRemovePacket(dataStore: ds));

    subscribe(ApplicationCommandPermissionsUpdatePacket(dataStore: ds));

    subscribe(GuildIntegrationsUpdatePacket(dataStore: ds));
    subscribe(IntegrationCreatePacket(dataStore: ds));
    subscribe(IntegrationUpdatePacket(dataStore: ds));
    subscribe(IntegrationDeletePacket(dataStore: ds));

    subscribe(AutomoderationRuleCreatePacket(marshaller: m));
    subscribe(AutoModerationRuleUpdatePacket(marshaller: m));
    subscribe(AutomoderationRuleDeletePacket(marshaller: m));
    subscribe(AutomoderationActionExecutionPacket(dataStore: ds));

    subscribe(GuildScheduledEventCreatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildScheduledEventUpdatePacket(marshaller: m, dataStore: ds));
    subscribe(GuildScheduledEventDeletePacket(marshaller: m, dataStore: ds));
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
