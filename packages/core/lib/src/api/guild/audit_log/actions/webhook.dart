import 'package:mineral/api.dart';

final class WebhookCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake webhookId,
  required final String webhookName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.webhookCreate, guildId, userId);
}

final class WebhookUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake webhookId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.webhookUpdate, guildId, userId);
}

final class WebhookDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake webhookId,
  required final String webhookName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.webhookDelete, guildId, userId);
}
