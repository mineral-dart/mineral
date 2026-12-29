import 'package:mineral/api.dart';

final class StickerCreateAuditLog extends AuditLog {
  final Snowflake stickerId;
  final Sticker sticker;

  StickerCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stickerId,
    required this.sticker,
  }) : super(AuditLogType.stickerCreate, guildId, userId);
}

final class StickerUpdateAuditLog extends AuditLog {
  final Snowflake stickerId;
  final Sticker sticker;
  final List<Change> changes;

  StickerUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stickerId,
    required this.changes,
    required this.sticker,
  }) : super(AuditLogType.stickerUpdate, guildId, userId);
}

final class StickerDeleteAuditLog extends AuditLog {
  final Snowflake stickerId;

  StickerDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.stickerId,
  }) : super(AuditLogType.stickerDelete, guildId, userId);
}
