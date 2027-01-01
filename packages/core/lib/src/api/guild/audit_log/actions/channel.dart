import 'package:mineral/api.dart';

final class ChannelCreateAuditLogAction({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Channel channel,
}) extends AuditLog {
  this : super(AuditLogType.channelCreate, guildId, userId);
}

final class ChannelUpdateAuditLogAction({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Channel channel,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.channelCreate, guildId, userId);
}

final class ChannelDeleteAuditLogAction({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake channelId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.channelCreate, guildId, userId);
}
