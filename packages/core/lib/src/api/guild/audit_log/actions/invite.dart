import 'package:mineral/api.dart';

final class InviteCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String inviteCode,
  required final int maxAge,
  required final int maxUses,
  required final bool temporary,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.inviteCreate, guildId, userId);
}

final class InviteUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String inviteCode,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.inviteUpdate, guildId, userId);
}

final class InviteDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String inviteCode,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(AuditLogType.inviteDelete, guildId, userId);
}
