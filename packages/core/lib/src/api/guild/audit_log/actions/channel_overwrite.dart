import 'package:mineral/api.dart';

final class ChannelOverwriteCreateAuditLog extends AuditLog {
  final Snowflake channelId;
  final Snowflake overwriteId;
  final String overwriteType;
  final List<Change> changes;

  ChannelOverwriteCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channelId,
    required this.overwriteId,
    required this.overwriteType,
    required this.changes,
  }) : super(AuditLogType.channelOverwriteCreate, guildId, userId);
}

final class ChannelOverwriteUpdateAuditLog extends AuditLog {
  final Snowflake channelId;
  final Snowflake overwriteId;
  final String overwriteType;
  final List<Change> changes;

  ChannelOverwriteUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channelId,
    required this.overwriteId,
    required this.overwriteType,
    required this.changes,
  }) : super(AuditLogType.channelOverwriteUpdate, guildId, userId);
}

final class ChannelOverwriteDeleteAuditLog extends AuditLog {
  final Snowflake channelId;
  final Snowflake overwriteId;
  final String overwriteType;

  ChannelOverwriteDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.channelId,
    required this.overwriteId,
    required this.overwriteType,
  }) : super(AuditLogType.channelOverwriteDelete, guildId, userId);
}
