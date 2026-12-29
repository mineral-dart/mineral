import 'package:mineral/api.dart';

final class StageInstanceCreateAuditLog extends AuditLog {
  final Snowflake stageInstanceId;
  final String topic;
  final Snowflake? channelId;

  StageInstanceCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stageInstanceId,
    required this.topic,
    this.channelId,
  }) : super(AuditLogType.stageInstanceCreate, guildId, userId);
}

final class StageInstanceUpdateAuditLog extends AuditLog {
  final Snowflake stageInstanceId;
  final List<Change> changes;

  StageInstanceUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stageInstanceId,
    required this.changes,
  }) : super(AuditLogType.stageInstanceUpdate, guildId, userId);
}

final class StageInstanceDeleteAuditLog extends AuditLog {
  final Snowflake stageInstanceId;
  final String topic;
  final Snowflake? channelId;

  StageInstanceDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stageInstanceId,
    required this.topic,
    this.channelId,
  }) : super(AuditLogType.stageInstanceDelete, guildId, userId);
}
