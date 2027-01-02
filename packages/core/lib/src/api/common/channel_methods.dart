import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class ChannelMethods(
  final Snowflake? _guildId,
  final Snowflake id, {
  required final EntityContext _ctx,
}) {
  DataStoreContract get _datastore => _ctx.datastore;
  Future<T> _update<T extends Channel>(
    ChannelBuilder builder, {
    String? reason,
  }) => _datastore.channel.update<T>(
    id.value,
    builder,
    guildId: _guildId?.value,
    reason: reason,
  );

  Future<T> setName<T extends Channel>(String name, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setName(name), reason: reason);

  Future<T> setDescription<T extends Channel>(String value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setTopic(value), reason: reason);

  Future<T> setCategory<T extends Channel>(Object value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setParentId(value), reason: reason);

  Future<T> setPosition<T extends Channel>(int value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setPosition(value), reason: reason);

  Future<T> setNsfw<T extends Channel>(bool value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setNsfw(value), reason: reason);

  Future<T> setArchived<T extends Channel>(bool value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setArchived(value), reason: reason);

  Future<T> setLocked<T extends Channel>(bool value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setLocked(value), reason: reason);

  Future<T> setRateLimitPerUser<T extends Channel>(
    Duration value, {
    String? reason,
  }) => _update<T>(
    ChannelBuilder(null)..setRateLimitPerUser(value),
    reason: reason,
  );

  /// Sets the time of inactivity after which a thread archives itself.
  Future<T> setAutoArchiveDuration<T extends Channel>(
    Duration value, {
    String? reason,
  }) => _update<T>(
    ChannelBuilder(null)..setAutoArchiveDuration(value),
    reason: reason,
  );

  Future<T> setDefaultAutoArchiveDuration<T extends Channel>(
    Duration value, {
    String? reason,
  }) => _update<T>(
    ChannelBuilder(null)..setDefaultAutoArchiveDuration(value),
    reason: reason,
  );

  Future<T> setDefaultThreadRateLimitPerUser<T extends Channel>(
    Duration value, {
    String? reason,
  }) => _update<T>(
    ChannelBuilder(null)..setDefaultThreadRateLimitPerUser(value),
    reason: reason,
  );

  Future<T> setBitrate<T extends Channel>(int value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setBitrate(value), reason: reason);

  Future<T> setUserLimit<T extends Channel>(int value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setUserLimit(value), reason: reason);

  Future<T> setRtcRegion<T extends Channel>(String value, {String? reason}) =>
      _update<T>(ChannelBuilder(null)..setRtcRegion(value), reason: reason);

  Future<T> setVideoQuality<T extends Channel>(
    VideoQuality value, {
    String? reason,
  }) => _update<T>(
    ChannelBuilder(null)..setVideoQualityMode(value),
    reason: reason,
  );

  Future<T> send<T extends Message>({
    required MessageBuilder builder,
    Object? guildId,
  }) async {
    return _datastore.message.send(guildId, id.value, builder);
  }

  Future<T> sendPoll<T extends Message>(Poll poll) async {
    return _datastore.message.sendPoll<T>(
      id.value,
      poll,
      guildId: _guildId?.value,
    );
  }

  Future<void> setPermissionOverwrite(
    ChannelPermissionOverwrite overwrite, {
    String? reason,
  }) => _datastore.channel.setPermissionOverwrite(
    id.value,
    overwrite,
    reason: reason,
  );

  Future<void> removePermissionOverwrite(Object targetId, {String? reason}) =>
      _datastore.channel.removePermissionOverwrite(
        id.value,
        targetId,
        reason: reason,
      );

  Future<void> addThreadMember(Object userId) =>
      _datastore.thread.addMember(id.value, userId);

  Future<void> removeThreadMember(Object userId) =>
      _datastore.thread.removeMember(id.value, userId);

  Future<void> delete({String? reason}) async {
    await _datastore.channel.delete(id.value, reason: reason);
  }
}
