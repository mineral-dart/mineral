import 'package:mineral/api.dart';

final class ApplicationCommandPermissionUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake applicationId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(.applicationCommandPermissionUpdate, guildId, userId);
}
