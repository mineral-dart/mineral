import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/services/cache/cache_collection.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class EmojiPart(super.marshaller, super.dataStore)
    extends BasePart
    implements EmojiPartContract {
  @override
  Future<Map<Snowflake, Emoji>> fetch(
    Object guildId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/emojis',
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);

    final emojis = await result.map((element) async {
      final raw = await marshaller.serializers.emojis.normalize({
        ...element,
        'guild_id': parsedGuildId,
      });
      return marshaller.serializers.emojis.serialize(raw);
    }).wait;

    return emojis.asMap().map((_, value) => MapEntry(value.id!, value));
  }

  @override
  Future<Emoji?> get(
    Object guildId,
    Object emojiId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final String key = marshaller.cacheKey.guildEmoji(
      parsedGuildId.value,
      emojiId,
    );

    final cachedEmoji = await marshaller.cache.getIndexed(
      marshaller.cacheKey.guildEmojiIndex(parsedGuildId.value),
      key,
    );
    if (!force && cachedEmoji != null) {
      final emoji = await marshaller.serializers.emojis.serialize(cachedEmoji);
      return emoji;
    }

    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/emojis/${idSegment(emojiId)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.emojis.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final emoji = await marshaller.serializers.emojis.serialize(raw);

    return emoji;
  }

  @override
  Future<Emoji> create(
    Object guildId,
    String name,
    Image image,
    List<Object> roles, {
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/emojis',
      body: {
        'name': name.replaceAll(' ', '_'),
        'image': image.base64,
        'roles': roles.isNotEmpty ? [...roles.map(Snowflake.parse)] : null,
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.emojis.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final emoji = await marshaller.serializers.emojis.serialize(raw);

    return emoji;
  }

  @override
  Future<Emoji> update({
    required Object id,
    required Object guildId,
    required Map<String, dynamic> payload,
    required String? reason,
  }) async {
    final emojiId = Snowflake.parse(id);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/emojis/${idSegment(emojiId)}',
      body: payload,
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.emojis.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final emoji = await marshaller.serializers.emojis.serialize(raw);

    return emoji;
  }

  @override
  Future<void> delete(Object guildId, Object emojiId, {String? reason}) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/emojis/${idSegment(emojiId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }
}
