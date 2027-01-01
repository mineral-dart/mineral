import 'package:mineral/api.dart';

final class StageInstanceCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stageInstanceId,
  required final String topic,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.stageInstanceCreate, guildId, userId);
}

final class StageInstanceUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stageInstanceId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(.stageInstanceUpdate, guildId, userId);
}

final class StageInstanceDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stageInstanceId,
  required final String topic,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.stageInstanceDelete, guildId, userId);
}
