import 'package:mineral/api.dart';

final class ApplicationCommandPermissionUpdateAuditLog extends AuditLog {
  final Snowflake applicationId;
  final List<Change> changes;

  ApplicationCommandPermissionUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.applicationId,
    required this.changes,
  }) : super(AuditLogType.applicationCommandPermissionUpdate, guildId, userId);
}
