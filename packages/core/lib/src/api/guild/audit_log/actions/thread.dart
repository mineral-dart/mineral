import 'package:mineral/api.dart';

final class ThreadCreateAuditLog extends AuditLog {
  final Snowflake threadId;
  final String threadName;
  final Snowflake? channelId;

  ThreadCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.threadId,
    required this.threadName,
    this.channelId,
  }) : super(AuditLogType.threadCreate, guildId, userId);
}

final class ThreadUpdateAuditLog extends AuditLog {
  final Snowflake threadId;
  final List<Change> changes;

  ThreadUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.threadId,
    required this.changes,
  }) : super(AuditLogType.threadUpdate, guildId, userId);
}

final class ThreadDeleteAuditLog extends AuditLog {
  final Snowflake threadId;
  final String threadName;
  final Snowflake? channelId;

  ThreadDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.threadId,
    required this.threadName,
    this.channelId,
  }) : super(AuditLogType.threadDelete, guildId, userId);
}
