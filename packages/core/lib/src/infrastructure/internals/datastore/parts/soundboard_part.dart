import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class SoundboardPart(super.marshaller, super.dataStore)
    extends BasePart
    implements SoundboardPartContract {
  @override
  Future<List<SoundboardSound>> fetchDefault() async {
    final req = Request.json(endpoint: '/soundboard-default-sounds');
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);
    return result.map(SoundboardSound.fromJson).toList();
  }

  @override
  Future<Map<Snowflake, SoundboardSound>> fetchForServer(Object guildId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/soundboard-sounds',
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    final items = (result['items'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final sounds = items.map(SoundboardSound.fromJson).toList();
    return {for (final s in sounds) s.soundId: s};
  }

  @override
  Future<SoundboardSound?> get(Object guildId, Object soundId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final id = Snowflake.parse(soundId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/soundboard-sounds/${idSegment(id)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    return SoundboardSound.fromJson(result);
  }

  @override
  Future<SoundboardSound> create(
    Object guildId, {
    required String name,
    required String sound,
    double? volume,
    Object? emojiId,
    String? emojiName,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final body = <String, dynamic>{
      'name': name,
      'sound': sound,
      'volume': ?volume,
      if (emojiId != null) 'emoji_id': Snowflake.parse(emojiId).value,
      'emoji_name': ?emojiName,
    };

    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/soundboard-sounds',
      body: body,
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );
    return SoundboardSound.fromJson(result);
  }

  @override
  Future<SoundboardSound> update(
    Object guildId,
    Object soundId, {
    String? name,
    double? volume,
    Object? emojiId,
    String? emojiName,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final id = Snowflake.parse(soundId);
    final body = <String, dynamic>{
      'name': ?name,
      'volume': ?volume,
      if (emojiId != null) 'emoji_id': Snowflake.parse(emojiId).value,
      'emoji_name': ?emojiName,
    };

    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/soundboard-sounds/${idSegment(id)}',
      body: body,
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );
    return SoundboardSound.fromJson(result);
  }

  @override
  Future<void> delete(Object guildId, Object soundId, {String? reason}) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final id = Snowflake.parse(soundId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/soundboard-sounds/${idSegment(id)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    await dataStore.requestBucket.delete<void>(req);
  }

  @override
  Future<void> sendToChannel(
    Object channelId, {
    required Object soundId,
    Object? sourceGuildId,
  }) async {
    final id = Snowflake.parse(channelId);
    final body = <String, dynamic>{
      'sound_id': Snowflake.parse(soundId).value,
      if (sourceGuildId != null)
        'source_guild_id': Snowflake.parse(sourceGuildId).value,
    };

    final req = Request.json(
      endpoint: '/channels/${idSegment(id)}/send-soundboard-sound',
      body: body,
    );
    await dataStore.requestBucket.post<void>(req);
  }
}
