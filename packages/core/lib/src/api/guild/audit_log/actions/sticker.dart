import 'package:mineral/api.dart';

final class StickerCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stickerId,
  required final Sticker sticker,
}) extends AuditLog {
  this : super(.stickerCreate, guildId, userId);
}

final class StickerUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stickerId,
  required final List<Change> changes,
  required final Sticker sticker,
}) extends AuditLog {
  this : super(.stickerUpdate, guildId, userId);
}

final class StickerDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake stickerId,
}) extends AuditLog {
  this : super(.stickerDelete, guildId, userId);
}
