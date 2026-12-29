import 'package:mineral/api.dart';

final class AutoModerationRuleCreateAuditLog extends AuditLog {
  final Snowflake ruleId;

  AutoModerationRuleCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.ruleId,
  }) : super(AuditLogType.autoModerationRuleCreate, guildId, userId);
}

final class AutoModerationRuleUpdateAuditLog extends AuditLog {
  final Snowflake ruleId;
  final List<Change> changes;

  AutoModerationRuleUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.ruleId,
    required this.changes,
  }) : super(AuditLogType.autoModerationRuleUpdate, guildId, userId);
}

final class AutoModerationRuleDeleteAuditLog extends AuditLog {
  final Snowflake ruleId;

  AutoModerationRuleDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.ruleId,
  }) : super(AuditLogType.autoModerationRuleDelete, guildId, userId);
}

final class AutoModerationBlockMessageAuditLog extends AuditLog {
  final Snowflake messageId;
  final String ruleTriggerType;

  AutoModerationBlockMessageAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.messageId,
    required this.ruleTriggerType,
  }) : super(AuditLogType.autoModerationBlockMessage, guildId, userId);
}

final class AutoModerationFlagToChannelAuditLog extends AuditLog {
  final Snowflake messageId;
  final Snowflake? channelId;

  AutoModerationFlagToChannelAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.messageId,
    this.channelId,
  }) : super(AuditLogType.autoModerationFlagToChannel, guildId, userId);
}

final class AutoModerationUserCommunicationDisabledAuditLog extends AuditLog {
  final int duration;

  AutoModerationUserCommunicationDisabledAuditLog({
    required Snowflake guildId,
    required Snowflake moderatorId,
    required super.ctx,
    required this.duration,
    required Snowflake userId,
  }) : super(
         AuditLogType.autoModerationUserCommunicationDisabled,
         guildId,
         moderatorId,
       );
}
