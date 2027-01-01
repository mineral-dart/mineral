import 'package:mineral/api.dart';

final class EmojiCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String emojiName,
}) extends AuditLog {
  this : super(AuditLogType.emojiCreate, guildId, userId);
}

final class EmojiUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String beforeEmojiName,
  required final String afterEmojiName,
}) extends AuditLog {
  this : super(AuditLogType.emojiUpdate, guildId, userId);
}

final class EmojiDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String emojiName,
}) extends AuditLog {
  this : super(AuditLogType.emojiDelete, guildId, userId);
}
