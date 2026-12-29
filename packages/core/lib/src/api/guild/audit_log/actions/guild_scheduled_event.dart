import 'package:mineral/api.dart';

final class GuildScheduledEventCreateAuditLog extends AuditLog {
  final Snowflake eventId;

  GuildScheduledEventCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.eventId,
  }) : super(AuditLogType.guildScheduledEventCreate, guildId, userId);
}

final class GuildScheduledEventUpdateAuditLog extends AuditLog {
  final Snowflake eventId;
  final List<Change> changes;

  GuildScheduledEventUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.eventId,
    required this.changes,
  }) : super(AuditLogType.guildScheduledEventUpdate, guildId, userId);
}

final class GuildScheduledEventDeleteAuditLog extends AuditLog {
  final Snowflake eventId;

  GuildScheduledEventDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.eventId,
  }) : super(AuditLogType.guildScheduledEventDelete, guildId, userId);
}
