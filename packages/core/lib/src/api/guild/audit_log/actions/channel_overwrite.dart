import 'package:mineral/api.dart';

final class ChannelOverwriteCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake channelId,
  required final Snowflake overwriteId,
  required final String overwriteType,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.channelOverwriteCreate, guildId, userId);
}

final class ChannelOverwriteUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake channelId,
  required final Snowflake overwriteId,
  required final String overwriteType,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.channelOverwriteUpdate, guildId, userId);
}

final class ChannelOverwriteDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake channelId,
  required final Snowflake overwriteId,
  required final String overwriteType,
}) extends AuditLog {
  this : super(AuditLogType.channelOverwriteDelete, guildId, userId);
}
