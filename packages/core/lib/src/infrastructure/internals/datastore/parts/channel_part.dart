import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class ChannelPart(super.marshaller, super.dataStore)
    extends BasePart
    implements ChannelPartContract {
  @override
  Future<Map<Snowflake, T>> fetch<T extends Channel>(
    Object guildId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/channels',
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);

    final channels = await result.map((element) async {
      final raw = await marshaller.serializers.channels.normalize(element);
      return marshaller.serializers.channels.serialize(raw);
    }).wait;

    return channels.asMap().map((_, value) {
      if (value is! T) {
        throw SerializationException(
          'Expected $T but got ${value.runtimeType}',
        );
      }
      return MapEntry(value.id, value);
    });
  }

  @override
  Future<T?> get<T extends Channel>(Object id, {bool force = false}) async {
    final channelId = Snowflake.parse(id);
    final String key = marshaller.cacheKey.channel(channelId.value);
    final cachedChannel = await marshaller.cache?.get(key);
    if (!force && cachedChannel != null) {
      final serialized = await marshaller.serializers.channels.serialize(
        cachedChannel,
      );
      if (serialized is! T) {
        throw SerializationException(
          'Expected $T but got ${serialized.runtimeType}',
        );
      }

      return serialized;
    }

    final req = Request.json(endpoint: '/channels/${idSegment(channelId)}');
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.channels.normalize(result);
    final serialized = await marshaller.serializers.channels.serialize(raw);
    if (serialized is! T) {
      throw SerializationException(
        'Expected $T but got ${serialized.runtimeType}',
      );
    }

    return serialized;
  }

  @override
  Future<T> create<T extends Channel>(
    Object? guildId,
    ChannelBuilderContract builder, {
    String? reason,
  }) async {
    final parsedGuildId = guildId != null ? Snowflake.parse(guildId) : null;
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/channels',
      body: builder.build(),
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.channels.normalize(result);
    final serialized = await marshaller.serializers.channels.serialize({
      ...raw,
      'guild_id': parsedGuildId,
    });
    if (serialized is! T) {
      throw SerializationException(
        'Expected $T but got ${serialized.runtimeType}',
      );
    }

    return serialized;
  }

  @override
  Future<PrivateChannel> createPrivateChannel(
    Object id,
    Object recipientId,
  ) async {
    final userId = Snowflake.parse(recipientId);
    final req = Request.json(
      endpoint: '/users/@me/channels',
      body: {'recipient_id': userId},
    );

    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.channels.normalize(result);
    final channel = await marshaller.serializers.channels.serialize(raw);

    return channel as PrivateChannel;
  }

  @override
  Future<T> update<T extends Channel>(
    Object id,
    ChannelBuilderContract builder, {
    Object? guildId,
    String? reason,
  }) async {
    final channelId = Snowflake.parse(id);
    final parsedGuildId = guildId != null ? Snowflake.parse(guildId) : null;
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}',
      body: builder.build(),
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.channels.normalize(result);
    final serialized = await marshaller.serializers.channels.serialize({
      ...raw,
      'guild_id': parsedGuildId,
    });
    if (serialized is! T) {
      throw SerializationException(
        'Expected $T but got ${serialized.runtimeType}',
      );
    }

    return serialized;
  }

  @override
  Future<void> delete(Object id, {String? reason}) async {
    final channelId = Snowflake.parse(id);
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> setVoiceStatus(
    Object id,
    String? status, {
    String? reason,
  }) async {
    if (status != null && status.runes.length > 500) {
      throw ArgumentError.value(
        status,
        'status',
        'must be at most 500 characters',
      );
    }

    final channelId = Snowflake.parse(id);
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/voice-status',
      body: {'status': status},
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> setPermissionOverwrite(
    Object id,
    ChannelPermissionOverwrite overwrite, {
    String? reason,
  }) async {
    if (overwrite.type == .unknown) {
      throw ArgumentError.value(
        overwrite.type,
        'overwrite',
        'must target a role or a member',
      );
    }

    final req = Request.json(
      endpoint:
          '/channels/${idSegment(id)}/permissions/${idSegment(overwrite.id)}',
      body: {
        'type': overwrite.type.value,
        'allow': listToBitfield(overwrite.allow).toString(),
        'deny': listToBitfield(overwrite.deny).toString(),
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> removePermissionOverwrite(
    Object id,
    Object targetId, {
    String? reason,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(id)}/permissions/${idSegment(targetId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }
}
