import 'package:mineral/api.dart';

final class ChannelCreateAuditLogAction extends AuditLog {
  final Channel channel;

  ChannelCreateAuditLogAction({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channel,
  }) : super(AuditLogType.channelCreate, guildId, userId);
}

final class ChannelUpdateAuditLogAction extends AuditLog {
  final Channel channel;
  final List<Change> changes;

  ChannelUpdateAuditLogAction({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channel,
    required this.changes,
  }) : super(AuditLogType.channelCreate, guildId, userId);
}

final class ChannelDeleteAuditLogAction extends AuditLog {
  final Snowflake channelId;
  final List<Change> changes;

  ChannelDeleteAuditLogAction({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channelId,
    required this.changes,
  }) : super(AuditLogType.channelCreate, guildId, userId);
}
