import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/api/common/image_asset.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/guild/voice_state.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class MemberPart(super.marshaller, super.dataStore)
    extends BasePart
    implements MemberPartContract {
  @override
  Future<Map<Snowflake, Member>> fetch(
    Object guildId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    const pageSize = 1000;
    final members = <Member>[];
    String? after;

    while (true) {
      final req = Request.json(
        endpoint: '/guilds/${idSegment(parsedGuildId)}/members',
        queryParameters: {'limit': '$pageSize', 'after': ?after},
      );
      final result = await dataStore.requestBucket
          .get<List<Map<String, dynamic>>>(req);

      final page = await result.map((element) async {
        final raw = await marshaller.serializers.member.normalize({
          ...element,
          'guild_id': parsedGuildId,
        });
        return marshaller.serializers.member.serialize(raw);
      }).wait;

      members.addAll(page);
      if (page.length < pageSize) {
        break;
      }
      after = page.last.id.value;
    }

    return members.asMap().map((_, value) => MapEntry(value.id, value));
  }

  @override
  Future<Member?> get(Object guildId, Object id, {bool force = false}) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final memberId = Snowflake.parse(id);
    final String key = marshaller.cacheKey.member(
      parsedGuildId.value,
      memberId.value,
    );

    final cachedMember = await marshaller.cache?.get(key);
    if (!force && cachedMember != null) {
      final member = await marshaller.serializers.member.serialize(
        cachedMember,
      );

      return member;
    }

    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(memberId)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.member.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final member = await marshaller.serializers.member.serialize(raw);

    return member;
  }

  @override
  Future<Member> update({
    required Object guildId,
    required Object memberId,
    required Map<String, dynamic> payload,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final userId = Snowflake.parse(memberId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(userId)}',
      body: payload,
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.member.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final member = await marshaller.serializers.member.serialize(raw);

    return member;
  }

  @override
  Future<Permissions> fetchPermissions(Object guildId, Object userId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final parsedUserId = Snowflake.parse(userId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/permissions/member/${idSegment(parsedUserId)}',
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return Permissions.fromInt(int.parse(result['permissions'] as String));
  }

  @override
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object userId, {
    bool? implicit,
  }) async {
    final parsedChannelId = Snowflake.parse(channelId);
    final parsedUserId = Snowflake.parse(userId);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(parsedChannelId)}/permissions/member/${idSegment(parsedUserId)}',
      queryParameters: {if (implicit != null) 'implicit': '$implicit'},
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return Permissions.fromInt(int.parse(result['permissions'] as String));
  }

  @override
  Future<void> ban({
    required Object guildId,
    required Duration? deleteSince,
    required Object memberId,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final userId = Snowflake.parse(memberId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/bans/${idSegment(userId)}',
      body: {
        if (deleteSince != null)
          'delete_message_seconds': deleteSince.inSeconds,
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> kick({
    required Object guildId,
    required Object memberId,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final userId = Snowflake.parse(memberId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(userId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<VoiceState?> getVoiceState(
    Object guildId,
    Object userId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final known = marshaller.serializers.voiceStates.of(
      parsedGuildId.value,
      userId,
    );
    if (!force && known != null) {
      return marshaller.serializers.voice.serialize(known);
    }

    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/voice-states/${idSegment(userId)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.voice.normalize(result);
    final voice = await marshaller.serializers.voice.serialize(raw);

    return voice;
  }

  @override
  Future<Member> updateCurrent({
    required Object guildId,
    String? nickname,
    Image? avatar,
    Image? banner,
    String? bio,
    String? reason,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/members/@me',
      body: {
        'nick': ?nickname,
        if (avatar != null) 'avatar': avatar.base64,
        if (banner != null) 'banner': banner.base64,
        'bio': ?bio,
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.member.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final member = await marshaller.serializers.member.serialize(raw);

    return member;
  }
}
