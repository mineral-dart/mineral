import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/message_pin.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class MessageManager<T extends BaseMessage> {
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
}
