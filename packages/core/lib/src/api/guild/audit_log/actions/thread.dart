import 'package:mineral/api.dart';

final class ThreadCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final String threadName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.threadCreate, guildId, userId);
}

final class ThreadUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(.threadUpdate, guildId, userId);
}

final class ThreadDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake threadId,
  required final String threadName,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.threadDelete, guildId, userId);
}
