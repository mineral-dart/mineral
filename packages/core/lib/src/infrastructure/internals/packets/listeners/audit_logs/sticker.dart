import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

Future<AuditLog> stickerCreateAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  final sticker = await ctx.datastore.sticker
      .get(json['guild_id'] as String, json['target_id'] as String)
      .orNotFound('sticker', json['target_id'] as String);

  return StickerCreateAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    stickerId: Snowflake.parse(json['target_id']),
    sticker: sticker,
    ctx: ctx,
  );
}

Future<AuditLog> stickerUpdateAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  final sticker = await ctx.datastore.sticker
      .get(json['guild_id'] as String, json['target_id'] as String)
      .orNotFound('sticker', json['target_id'] as String);

  return StickerUpdateAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    stickerId: Snowflake.parse(json['target_id']),
    changes: List<Map<String, dynamic>>.from(
      json['changes'] as Iterable<dynamic>,
    ).map(Change.fromJson).toList(),
    sticker: sticker,
    ctx: ctx,
  );
}

Future<AuditLog> stickerDeleteAuditLogHandler(
  Map<String, dynamic> json,
  EntityContext ctx,
) async {
  return StickerDeleteAuditLog(
    guildId: Snowflake.parse(json['guild_id']),
    userId: Snowflake.parse(json['user_id']),
    stickerId: Snowflake.parse(json['target_id']),
    ctx: ctx,
  );
}
