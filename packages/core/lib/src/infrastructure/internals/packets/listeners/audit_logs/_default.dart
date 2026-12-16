import 'package:mineral/api.dart';
import 'package:mineral/src/api/guild/audit_log/audit_log_action.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

Future<AuditLog> unknownAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx, {
  AuditLogType type = AuditLogType.unknown,
}) async {
  return UnknownAuditLogAction(
    type: type,
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.nullable(json['user_id']),
    ctx: ctx,
  );
}
