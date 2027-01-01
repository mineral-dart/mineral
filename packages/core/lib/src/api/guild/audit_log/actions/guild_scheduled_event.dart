import 'package:mineral/api.dart';

final class GuildScheduledEventCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake eventId,
}) extends AuditLog {
  this : super(.guildScheduledEventCreate, guildId, userId);
}

final class GuildScheduledEventUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake eventId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(.guildScheduledEventUpdate, guildId, userId);
}

final class GuildScheduledEventDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake eventId,
}) extends AuditLog {
  this : super(.guildScheduledEventDelete, guildId, userId);
}
