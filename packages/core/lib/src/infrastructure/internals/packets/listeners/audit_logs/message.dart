import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/audit_number.dart';

Future<AuditLog> messageDeleteAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  return MessageDeleteAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    messageId: Snowflake.parse(json['target_id']),
    channelId: Snowflake.nullable(json['options']?['channel_id']),
    ctx: ctx,
  );
}

Future<AuditLog> messageBulkDeleteAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  return MessageBulkDeleteAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    count: auditNumber(json['options']?['count']),
    channelId: Snowflake.nullable(json['options']?['channel_id']),
    ctx: ctx,
  );
}

Future<AuditLog> messagePinAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  return MessagePinAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    messageId: Snowflake.parse(json['options']?['message_id']),
    channelId: Snowflake.nullable(json['options']?['channel_id']),
    ctx: ctx,
  );
}

Future<AuditLog> messageUnpinAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  return MessageUnpinAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    messageId: Snowflake.parse(json['options']?['message_id']),
    channelId: Snowflake.nullable(json['options']?['channel_id']),
    ctx: ctx,
  );
}
