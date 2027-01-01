import 'package:mineral/api.dart';

final class ThreadCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final String threadName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.threadCreate, guildId, userId);
}

final class ThreadUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.threadUpdate, guildId, userId);
}

final class ThreadDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final String threadName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.threadDelete, guildId, userId);
}
