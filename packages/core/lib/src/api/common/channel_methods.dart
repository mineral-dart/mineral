import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class ChannelMethods(
  final Snowflake? _guildId,
  final Snowflake id, {
  required final EntityContext _ctx,
}) {
  DataStoreContract get _datastore => _ctx.datastore;
  Future<void> setName(String name, {String? reason}) async {
    final builder = ChannelBuilder(null)..setName(name);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setDescription(String value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setTopic(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setCategory(Object value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setParentId(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setPosition(int value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setPosition(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setNsfw(bool value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setNsfw(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setArchived(bool value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setArchived(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setLocked(bool value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setLocked(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setRateLimitPerUser(Duration value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setRateLimitPerUser(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  /// Sets the time of inactivity after which a thread archives itself.
  Future<void> setAutoArchiveDuration(Duration value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setAutoArchiveDuration(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) async {
    final builder = ChannelBuilder(null)..setDefaultAutoArchiveDuration(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) async {
    final builder = ChannelBuilder(null)
      ..setDefaultThreadRateLimitPerUser(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setBitrate(int value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setBitrate(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setUserLimit(int value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setUserLimit(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setRtcRegion(String value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setRtcRegion(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

  Future<void> setVideoQuality(VideoQuality value, {String? reason}) async {
    final builder = ChannelBuilder(null)..setVideoQualityMode(value);
    await _datastore.channel.update(
      id.value,
      builder,
      guildId: _guildId?.value,
      reason: reason,
    );
  }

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
