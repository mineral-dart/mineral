import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/guild/audit_log/audit_log.dart';
import 'package:mineral/src/api/guild/audit_log/audit_log_action.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/_default.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/application_command_permission.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/auto_moderation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/channel.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/channel_overwrite.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/emoji.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/guild.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/guild_scheduled_event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/integration.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/invite.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/member.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/message.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/other.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/role.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/stage_instance.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/sticker.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/thread.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/webhook.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildAuditLogEntryCreatePacket({
  required final LoggerContract logger,
  required final EntityContext _ctx,
}) implements EventPacket {
  @override
  PacketType get packetType => .guildAuditLogEntryCreate;

  @override
  Set<Event> get events => const {.guildAuditLog};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final ctx = _ctx;
    final auditLogType = AuditLogType.values.firstWhere(
      (element) => element.value == payload['action_type'],
      orElse: () => AuditLogType.unknown,
    );

    final auditLog = await switch (auditLogType) {
      // Emoji
      .emojiCreate => emojiCreateAuditLogHandler(payload, ctx),
      .emojiUpdate => emojiUpdateAuditLogHandler(payload, ctx),
      .emojiDelete => emojiDeleteAuditLogHandler(payload, ctx),

      // Role
      .roleCreate => roleCreateAuditLogHandler(payload, ctx),
      .roleUpdate => roleUpdateAuditLogHandler(payload, ctx),
      .roleDelete => roleDeleteAuditLogHandler(payload, ctx),

      // Guild
      .guildUpdate => guildUpdateAuditLogHandler(payload, ctx),

      // Channel
      .channelCreate => channelCreateAuditLogHandler(payload, ctx),
      .channelUpdate => channelUpdateAuditLogHandler(payload, ctx),
      .channelDelete => channelDeleteAuditLogHandler(payload, ctx),

      // Channel Overwrite
      .channelOverwriteCreate => channelOverwriteCreateAuditLogHandler(
        payload,
        ctx,
      ),
      .channelOverwriteUpdate => channelOverwriteUpdateAuditLogHandler(
        payload,
        ctx,
      ),
      .channelOverwriteDelete => channelOverwriteDeleteAuditLogHandler(
        payload,
        ctx,
      ),

      // Member
      .memberKick => memberKickAuditLogHandler(payload, ctx),
      .memberPrune => memberPruneAuditLogHandler(payload, ctx),
      .memberBanAdd => memberBanAddAuditLogHandler(payload, ctx),
      .memberBanRemove => memberBanRemoveAuditLogHandler(payload, ctx),
      .memberUpdate => memberUpdateAuditLogHandler(payload, ctx),
      .memberRoleUpdate => memberRoleUpdateAuditLogHandler(payload, ctx),
      .memberMove => memberMoveAuditLogHandler(payload, ctx),
      .memberDisconnect => memberDisconnectAuditLogHandler(payload, ctx),
      .botAdd => botAddAuditLogHandler(payload, ctx),

      // Invite
      .inviteCreate => inviteCreateAuditLogHandler(payload, ctx),
      .inviteUpdate => inviteUpdateAuditLogHandler(payload, ctx),
      .inviteDelete => inviteDeleteAuditLogHandler(payload, ctx),

      // Webhook
      .webhookCreate => webhookCreateAuditLogHandler(payload, ctx),
      .webhookUpdate => webhookUpdateAuditLogHandler(payload, ctx),
      .webhookDelete => webhookDeleteAuditLogHandler(payload, ctx),

      // Message
      .messageDelete => messageDeleteAuditLogHandler(payload, ctx),
      .messageBulkDelete => messageBulkDeleteAuditLogHandler(payload, ctx),
      .messagePin => messagePinAuditLogHandler(payload, ctx),
      .messageUnpin => messageUnpinAuditLogHandler(payload, ctx),

      // Integration
      .integrationCreate => integrationCreateAuditLogHandler(payload, ctx),
      .integrationUpdate => integrationUpdateAuditLogHandler(payload, ctx),
      .integrationDelete => integrationDeleteAuditLogHandler(payload, ctx),

      // Stage Instance
      .stageInstanceCreate => stageInstanceCreateAuditLogHandler(payload, ctx),
      .stageInstanceUpdate => stageInstanceUpdateAuditLogHandler(payload, ctx),
      .stageInstanceDelete => stageInstanceDeleteAuditLogHandler(payload, ctx),

      // Sticker
      .stickerCreate => stickerCreateAuditLogHandler(payload, ctx),
      .stickerUpdate => stickerUpdateAuditLogHandler(payload, ctx),
      .stickerDelete => stickerDeleteAuditLogHandler(payload, ctx),

      // Guild Scheduled Event
      .guildScheduledEventCreate => guildScheduledEventCreateAuditLogHandler(
        payload,
        ctx,
      ),
      .guildScheduledEventUpdate => guildScheduledEventUpdateAuditLogHandler(
        payload,
        ctx,
      ),
      .guildScheduledEventDelete => guildScheduledEventDeleteAuditLogHandler(
        payload,
        ctx,
      ),

      // Thread
      .threadCreate => threadCreateAuditLogHandler(payload, ctx),
      .threadUpdate => threadUpdateAuditLogHandler(payload, ctx),
      .threadDelete => threadDeleteAuditLogHandler(payload, ctx),

      // Application Command Permission
      .applicationCommandPermissionUpdate =>
        applicationCommandPermissionUpdateAuditLogHandler(payload, ctx),

      // Auto Moderation
      .autoModerationRuleCreate => autoModerationRuleCreateAuditLogHandler(
        payload,
        ctx,
      ),
      .autoModerationRuleUpdate => autoModerationRuleUpdateAuditLogHandler(
        payload,
        ctx,
      ),
      .autoModerationRuleDelete => autoModerationRuleDeleteAuditLogHandler(
        payload,
        ctx,
      ),
      .autoModerationBlockMessage => autoModerationBlockMessageAuditLogHandler(
        payload,
        ctx,
      ),
      .autoModerationFlagToChannel =>
        autoModerationFlagToChannelAuditLogHandler(payload, ctx),
      .autoModerationUserCommunicationDisabled =>
        autoModerationUserCommunicationDisabledAuditLogHandler(payload, ctx),

      // Creator Monetization
      .creatorMonetizationRequestCreated =>
        creatorMonetizationRequestCreatedAuditLogHandler(payload, ctx),
      .creatorMonetizationTermsAccepted =>
        creatorMonetizationTermsAcceptedAuditLogHandler(payload, ctx),

      // Onboarding
      .onboardingPromptCreate => onboardingPromptCreateAuditLogHandler(
        payload,
        ctx,
      ),
      .onboardingPromptUpdate => onboardingPromptUpdateAuditLogHandler(
        payload,
        ctx,
      ),
      .onboardingPromptDelete => onboardingPromptDeleteAuditLogHandler(
        payload,
        ctx,
      ),
      .onboardingCreate => onboardingCreateAuditLogHandler(payload, ctx),
      .onboardingUpdate => onboardingUpdateAuditLogHandler(payload, ctx),

      // Home Settings
      .homeSettingsCreate => homeSettingsCreateAuditLogHandler(payload, ctx),
      .homeSettingsUpdate => homeSettingsUpdateAuditLogHandler(payload, ctx),
      _ => unknownAuditLogHandler(payload, ctx, type: auditLogType),
    };

    if (auditLog case final UnknownAuditLogAction action) {
      logger.warn('Audit log action not found ${action.type}');
    }

    dispatch<GuildAuditLogArgs>(
      event: .guildAuditLog,
      payload: (audit: auditLog),
    );
  }
}
