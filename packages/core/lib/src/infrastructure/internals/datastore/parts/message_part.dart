import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/attachment.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class MessagePart extends BasePart implements MessagePartContract {
  /// Sent when the builder has no allowed mentions of its own.
  final AllowedMentions? allowedMentions;

  MessagePart(super.marshaller, super.dataStore, {this.allowedMentions});

  /// Discord leaves `guild_id` out of the messages it returns over REST, so the
  /// caller provides it when it knows the guild.
  Future<T> _toMessage<T extends BaseMessage>(
    Map<String, dynamic> body,
    Object? guildId,
  ) async {
    final raw = await marshaller.serializers.message.normalize({
      ...body,
      'guild_id': body['guild_id'] ?? guildId?.toString(),
    });
    return _serialize<T>(raw);
  }

  Future<T> _serialize<T extends BaseMessage>(Map<String, dynamic> raw) async {
    final BaseMessage message = await marshaller.serializers.message.serialize(
      raw,
    );
    if (message is! T) {
      throw SerializationException(
        'Expected $T but got ${message.runtimeType}',
      );
    }
    return message;
  }

  Future<Snowflake?> _guildOf(Snowflake channelId) async {
    try {
      final channel = await dataStore.channel.get<Channel>(
        channelId.value,
        false,
      );
      return channel is GuildChannel ? channel.guildId : null;
    } on HttpStatusException {
      return null;
    }
  }

  @override
  Future<Map<Snowflake, T>> fetch<T extends BaseMessage>(
    Object channelId, {
    Snowflake? around,
    Snowflake? before,
    Snowflake? after,
    int? limit,
    Object? guildId,
  }) async {
    final query = {
      if (around != null) 'around': around.value,
      if (before != null) 'before': before.value,
      if (after != null) 'after': after.value,
      if (limit != null) 'limit': limit,
    };

    final req = Request.json(
      endpoint: query.isEmpty
          ? '/channels/${idSegment(channelId)}/messages'
          : '/channels/${idSegment(channelId)}/messages?${query.entries.map((e) => '${e.key}=${e.value}').join('&')}',
    );
    final body = await dataStore.requestBucket.get<List<dynamic>>(req);

    final messages = await Future.wait(
      body.map((e) => _toMessage<T>(e as Map<String, dynamic>, guildId)),
    );

    return {for (final message in messages) message.id: message};
  }

  @override
  Future<T?> get<T extends BaseMessage>(
    Object channelId,
    Object id,
    bool force, {
    Object? guildId,
  }) async {
    final messageId = Snowflake.parse(id);
    final cacheKey = marshaller.cacheKey.message(channelId, messageId.value);
    final cachedMessage = await marshaller.cache?.get(cacheKey);
    if (!force && cachedMessage != null) {
      return _serialize<T>({
        ...cachedMessage,
        'guild_id': cachedMessage['guild_id'] ?? guildId?.toString(),
      });
    }

    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}',
    );
    final body = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return _toMessage<T>(body, guildId);
  }

  @override
  Future<T> update<T extends Message>({
    required Object id,
    required Object channelId,
    required MessageBuilder builder,
    Object? guildId,
  }) async {
    final messageId = Snowflake.parse(id);
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    final payload = {
      'flags': MessageFlagType.isComponentV2.value,
      'components': components,
      if (mentions != null) 'allowed_mentions': mentions.toJson(),
    };
    final req = switch (files.isEmpty) {
      true => Request.json(
        endpoint:
            '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}',
        body: payload,
      ),
      false => Request.formData(
        endpoint:
            '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}',
        body: payload,
        files: files,
      ),
    };

    final body = await dataStore.requestBucket.patch<Map<String, dynamic>>(req);

    return _toMessage<T>(body, guildId);
  }

  @override
  Future<MessagePinPage<T>> fetchPins<T extends Message>(
    Object channelId, {
    DateTime? before,
    int? limit,
    Object? guildId,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/messages/pins',
      queryParameters: {
        if (before != null) 'before': before.toUtc().toIso8601String(),
        if (limit != null) 'limit': limit.toString(),
      },
    );
    final body = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    final items = await Future.wait(
      (body['items'] as List<dynamic>).map((e) async {
        final pin = e as Map<String, dynamic>;
        final message = await _toMessage<T>(
          pin['message'] as Map<String, dynamic>,
          guildId,
        );
        return MessagePin<T>(
          message: message,
          pinnedAt: DateTime.parse(pin['pinned_at'] as String),
        );
      }),
    );

    return MessagePinPage<T>(
      items: items,
      hasMore: body['has_more'] as bool? ?? false,
    );
  }

  @override
  Future<void> pin(Snowflake channelId, Snowflake id) async {
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/pins/${idSegment(id)}',
    );
    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> unpin(Snowflake channelId, Snowflake id) async {
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/pins/${idSegment(id)}',
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> crosspost(Snowflake channelId, Snowflake id) async {
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(id)}/crosspost',
    );
    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<void> delete(
    Snowflake channelId,
    Snowflake id, {
    String? reason,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/messages/${idSegment(id)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> bulkDelete(
    Snowflake channelId,
    List<Snowflake> ids, {
    String? reason,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/messages/bulk-delete',
      body: {
        'messages': [for (final id in ids) idSegment(id)],
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<T> updateAttachments<T extends Message>({
    required Object id,
    required Object channelId,
    required List<AttachmentUpdate> attachments,
    Object? guildId,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/messages/${idSegment(id)}',
      body: {
        'attachments': attachments.map((element) => element.toJson()).toList(),
      },
    );
    final body = await dataStore.requestBucket.patch<Map<String, dynamic>>(req);

    return _toMessage<T>(body, guildId);
  }

  @override
  Future<T> send<T extends Message>(
    String? guildId,
    String channelId,
    MessageBuilder builder,
  ) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    final payload = {
      'flags': MessageFlagType.isComponentV2.value,
      'components': components,
      if (mentions != null) 'allowed_mentions': mentions.toJson(),
    };
    final req = switch (files.isEmpty) {
      true => Request.json(
        endpoint: '/channels/${idSegment(channelId)}/messages',
        body: payload,
      ),
      false => Request.formData(
        endpoint: '/channels/${idSegment(channelId)}/messages',
        body: payload,
        files: files,
      ),
    };

    final body = await dataStore.requestBucket.post<Map<String, dynamic>>(req);

    return _toMessage<T>(body, guildId);
  }

  @override
  Future<R> reply<T extends Channel, R extends Message>(
    Snowflake id,
    Snowflake channelId,
    MessageBuilder builder, {
    Object? guildId,
  }) async {
    final (components, files) = makeAttachmentFromBuilder(builder);
    final mentions = builder.allowedMentions ?? allowedMentions;

    final payload = {
      'flags': MessageFlagType.isComponentV2.value,
      'components': components,
      'message_reference': {'message_id': id, 'channel_id': channelId},
      if (mentions != null) 'allowed_mentions': mentions.toJson(),
    };

    final req = Request.auto(
      endpoint: '/channels/${idSegment(channelId)}/messages',
      body: payload,
      files: files,
    );

    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    return _toMessage<R>(result, guildId);
  }

  @override
  Future<T> forward<T extends Message>(
    Snowflake targetChannelId, {
    required Snowflake messageId,
    required Snowflake sourceChannelId,
    Snowflake? guildId,
  }) async {
    final ref = <String, dynamic>{
      'type': 1,
      'message_id': messageId.value,
      'channel_id': sourceChannelId.value,
      if (guildId != null) 'guild_id': guildId.value,
    };

    final req = Request.json(
      endpoint: '/channels/${idSegment(targetChannelId.value)}/messages',
      body: {'message_reference': ref},
    );

    final body = await dataStore.requestBucket.post<Map<String, dynamic>>(req);

    return _toMessage<T>(
      body,
      body['guild_id'] ?? await _guildOf(targetChannelId),
    );
  }

  @override
  Future<T> sendPoll<T extends Message>(
    String channelId,
    Poll poll, {
    Object? guildId,
  }) async {
    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/messages',
      body: {'poll': marshaller.serializers.poll.deserialize(poll)},
    );
    final body = await dataStore.requestBucket.post<Map<String, dynamic>>(req);

    return _toMessage<T>(body, guildId);
  }

  @override
  Future<PollAnswerVote> getPollVotes(
    Snowflake? guildId,
    Snowflake channelId,
    Snowflake messageId,
    int answerId,
  ) async {
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId.value)}/polls/${idSegment(messageId.value)}/answers/${idSegment(answerId)}',
    );
    final body = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    body['id'] = answerId;
    body['message_id'] = messageId.value;
    body['channel_id'] = channelId.value;
    body['guild_id'] = guildId?.value;

    final answerPayload = await marshaller.serializers.pollAnswerVote.normalize(
      body,
    );

    final answer = await marshaller.serializers.pollAnswerVote.serialize(
      answerPayload,
    );

    return answer;
  }

  @override
  Future<MessageSearchResult> search(
    Object guildId,
    MessageSearchQuery query,
  ) async {
    final parameters = query.toQuery();
    final req = Request.json(
      endpoint: Uri(
        path: '/guilds/${idSegment(guildId)}/messages/search',
        queryParameters: parameters.isEmpty ? null : parameters,
      ).toString(),
    );
    final body = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    if (body['code'] == 110000 && !body.containsKey('messages')) {
      final retryAfter = body['retry_after'];
      final seconds = retryAfter is num ? retryAfter.toDouble() : 1.0;
      throw MessageSearchIndexNotReady(
        Duration(milliseconds: (seconds * 1000).round()),
      );
    }

    final groups = body['messages'] as List<dynamic>? ?? const [];
    final messages = await Future.wait(
      groups
          .expand((group) => group as List<dynamic>)
          .map((e) => _toMessage<Message>(e as Map<String, dynamic>, guildId)),
    );

    return MessageSearchResult(
      messages: messages,
      totalResults: body['total_results'] as int? ?? messages.length,
      doingDeepHistoricalIndex:
          body['doing_deep_historical_index'] as bool? ?? false,
    );
  }
}
