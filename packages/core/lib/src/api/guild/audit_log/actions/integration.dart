import 'package:mineral/api.dart';

final class IntegrationCreateAuditLog extends AuditLog {
  final Snowflake integrationId;
  final String integrationType;

  IntegrationCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.integrationId,
    required this.integrationType,
  }) : super(AuditLogType.integrationCreate, guildId, userId);
}

final class IntegrationUpdateAuditLog extends AuditLog {
  final Snowflake integrationId;
  final List<Change> changes;

  IntegrationUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.integrationId,
    required this.changes,
  }) : super(AuditLogType.integrationUpdate, guildId, userId);
}

final class IntegrationDeleteAuditLog extends AuditLog {
  final Snowflake integrationId;
  final String integrationType;

  IntegrationDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.integrationId,
    required this.integrationType,
  }) : super(AuditLogType.integrationDelete, guildId, userId);
}
