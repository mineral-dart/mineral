import 'package:mineral/api.dart';

final class EmojiCreateAuditLog extends AuditLog {
  final String emojiName;

  EmojiCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.emojiName,
  }) : super(AuditLogType.emojiCreate, guildId, userId);
}

final class EmojiUpdateAuditLog extends AuditLog {
  final String beforeEmojiName;
  final String afterEmojiName;

  EmojiUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.beforeEmojiName,
    required this.afterEmojiName,
  }) : super(AuditLogType.emojiUpdate, guildId, userId);
}

final class EmojiDeleteAuditLog extends AuditLog {
  final String emojiName;

  EmojiDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.emojiName,
  }) : super(AuditLogType.emojiDelete, guildId, userId);
}
