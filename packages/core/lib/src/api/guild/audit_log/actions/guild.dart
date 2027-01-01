import 'package:mineral/api.dart';

final class GuildUpdateAuditLogAction({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Guild guild,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.guildUpdate, guildId, userId);
}
