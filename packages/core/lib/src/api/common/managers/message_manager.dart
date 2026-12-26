import 'dart:convert';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/components/attached_file.dart';
import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/message_pin.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/transcript.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

const _pageSize = 100;

final class MessageManager<T extends BaseMessage> {
  static const _bulkSize = 100;

  /// Discord refuses the whole request when one message is over 14 days old.
  /// The minute covers the time the request takes.
  static const _bulkMaxAge = Duration(days: 13, hours: 23, minutes: 59);

  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake _channelId;
  final Snowflake? _guildId;

  MessageManager(
    this._channelId, {
    required EntityContext ctx,
    Snowflake? guildId,
  }) : _ctx = ctx,
       _guildId = guildId;

  /// Get a message by its id, or `null` when it does not exist.
  /// ```dart
  /// final message = await channel.messages.get(messageId);
  /// ```
  Future<T?> get(Snowflake id, {bool force = false}) => _datastore.message
      .get<T>(_channelId.value, id.value, force, guildId: _guildId?.value)
      .nullIfNotFound();

  Future<T> getOrFail(Snowflake id, {bool force = false}) async {
    final message = await get(id, force: force);
    return message ?? (throw StateError('Unable to resolve the message $id.'));
  }

  /// Reads the messages of the channel from the newest to the oldest, one page
  /// of 100 at a time. Pages are requested as the stream is consumed.
  ///
  /// Without [limit], the whole channel is read.
  /// ```dart
  /// await for (final message in channel.messages.history(limit: 500)) {
  ///   print(message.content);
  /// }
  /// ```
  Stream<T> history({int? limit, Snowflake? before}) async* {
    var remaining = limit;
    var cursor = before;

    while (remaining == null || remaining > 0) {
      final size = min(remaining ?? _pageSize, _pageSize);
      final page = await fetch(before: cursor, limit: size);
      yield* Stream.fromIterable(page.values);

      if (page.length < size) {
        return;
      }
      cursor = page.keys.last;
      remaining = remaining == null ? null : remaining - page.length;
    }
  }

  /// Writes the messages of the channel in a text file, oldest first.
  ///
  /// A line has the date (UTC), the author and the text of a message, then the
  /// address of its attachments. Without the message content intent, Discord
  /// sends no text for the messages of the members.
  /// ```dart
  /// final transcript = await ticket.messages.transcript();
  /// await logs.send(MessageBuilder()..addFile(transcript));
  /// ```
  Future<AttachedFile> transcript({
    int? limit,
    String name = 'transcript.txt',
  }) async {
    final messages = await history(limit: limit).toList();
    return AttachedFile.fromBytes(
      utf8.encode(formatTranscript(messages.reversed)),
      name,
    );
  }

  Future<Map<Snowflake, T>> fetch({
    Snowflake? around,
    Snowflake? before,
    Snowflake? after,
    int? limit,
  }) => _datastore.message.fetch<T>(
    _channelId.value,
    around: around,
    before: before,
    after: after,
    limit: limit,
    guildId: _guildId?.value,
  );

  /// Fetches one page of this channel's pins, newest pin first.
  ///
  /// Pass the last `pinnedAt` as [before] to read the next page.
  Future<MessagePinPage<M>> fetchPins<M extends Message>({
    DateTime? before,
    int? limit,
  }) => _datastore.message.fetchPins<M>(
    _channelId.value,
    before: before,
    limit: limit,
    guildId: _guildId?.value,
  );

  /// Deletes several messages of a guild channel with one request for 100
  /// messages. The bot needs `Permission.manageMessages`.
  ///
  /// Discord refuses messages over 14 days old here. They are left in place and
  /// their ids are returned, so you can delete them one by one if you need to.
  ///
  /// ```dart
  /// final messages = await channel.messages.fetch(limit: 50);
  /// await channel.messages.bulkDelete(messages.keys);
  /// ```
  Future<List<Snowflake>> bulkDelete(
    Iterable<Snowflake> ids, {
    String? reason,
  }) async {
    final oldest = DateTime.now().subtract(_bulkMaxAge);
    final (tooOld, recent) = ids.toSet().partition(
      (id) => id.createdAt.isBefore(oldest),
    );

    for (final slice in recent.slices(_bulkSize)) {
      // Discord wants at least two messages in a bulk request.
      if (slice case [final id]) {
        await _datastore.message.delete(_channelId, id, reason: reason);
      } else {
        await _datastore.message.bulkDelete(_channelId, slice, reason: reason);
      }
    }

    return tooOld;
  }
}

extension<E> on Iterable<E> {
  (List<E>, List<E>) partition(bool Function(E) test) {
    final groups = groupListsBy(test);
    return (groups[true] ?? [], groups[false] ?? []);
  }
}
