import 'package:mineral/api.dart';

final class AutoModerationRuleCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake ruleId,
}) extends AuditLog {
  this : super(AuditLogType.autoModerationRuleCreate, guildId, userId);
}

final class AutoModerationRuleUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake ruleId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.autoModerationRuleUpdate, guildId, userId);
}

final class AutoModerationRuleDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake ruleId,
}) extends AuditLog {
  this : super(AuditLogType.autoModerationRuleDelete, guildId, userId);
}

final class AutoModerationBlockMessageAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake messageId,
  required final String ruleTriggerType,
}) extends AuditLog {
  this : super(AuditLogType.autoModerationBlockMessage, guildId, userId);
}

final class AutoModerationFlagToChannelAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake messageId,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.autoModerationFlagToChannel, guildId, userId);
}

final class AutoModerationUserCommunicationDisabledAuditLog({
  required Snowflake guildId,
  required Snowflake moderatorId,
  required super.ctx,
  required final int duration,
  required Snowflake userId,
}) extends AuditLog {
  this
    : super(
        AuditLogType.autoModerationUserCommunicationDisabled,
        guildId,
        moderatorId,
      );
}
