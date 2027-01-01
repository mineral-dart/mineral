import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';

final class ReactionPart extends BasePart implements ReactionPartContract {
  ReactionPart(super.marshaller, super.dataStore);

  String _encodeEmoji(PartialEmoji emoji) {
    final name = textSegment(emoji.name);
    final id = emoji.id;
    return id != null ? '$name:${idSegment(id)}' : name;
  }

  @override
  Future<Map<Snowflake, User>> getUsersForEmoji(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  ) async {
    final value = _encodeEmoji(emoji);

    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions/$value',
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);

    final users = await result.map((element) async {
      final raw = await marshaller.serializers.user.normalize(element);
      return marshaller.serializers.user.serialize(raw);
    }).wait;

    return users.asMap().map((key, value) => MapEntry(value.id, value));
  }

  @override
  Future<void> add(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  ) async {
    final value = _encodeEmoji(emoji);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions/$value/@me',
    );
    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> remove(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  ) async {
    final value = _encodeEmoji(emoji);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions/$value/@me',
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> removeAll(Object channelId, Object messageId) {
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions',
    );
    return dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> removeForEmoji(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  ) {
    final value = _encodeEmoji(emoji);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions/$value',
    );
    return dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> removeForUser(
    Object userId,
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  ) async {
    final value = _encodeEmoji(emoji);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(channelId)}/messages/${idSegment(messageId)}/reactions/$value/${idSegment(userId)}',
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }
}
