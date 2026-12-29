import 'package:mineral/api.dart';

final class GuildUpdateAuditLogAction extends AuditLog {
  final Guild guild;
  final List<Change> changes;

  GuildUpdateAuditLogAction({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.guild,
    required this.changes,
  }) : super(AuditLogType.guildUpdate, guildId, userId);
}
