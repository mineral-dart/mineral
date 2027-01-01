import 'package:mineral/api.dart';

final class IntegrationCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake integrationId,
  required final String integrationType,
}) extends AuditLog {
  this : super(AuditLogType.integrationCreate, guildId, userId);
}

final class IntegrationUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake integrationId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.integrationUpdate, guildId, userId);
}

final class IntegrationDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake integrationId,
  required final String integrationType,
}) extends AuditLog {
  this : super(AuditLogType.integrationDelete, guildId, userId);
}
