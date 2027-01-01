import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

abstract interface class GuildThreadManager {
  Future<ThreadResult> fetchActives();
}

abstract interface class ChannelThreadManager {
  Future<Map<Snowflake, PublicThreadChannel>> fetchPublicArchived();

  Future<Map<Snowflake, PrivateThreadChannel>> fetchPrivateArchived();

  Future<T> createWithoutMessage<T extends ThreadChannel>(
    ThreadChannelBuilder builder,
  );
}

final class ThreadsManager(
  final Snowflake? _guildId,
  final Snowflake? _channelId, {
  required final EntityContext _ctx,
}) implements GuildThreadManager, ChannelThreadManager {
  DataStoreContract get _datastore => _ctx.datastore;

  @override
  Future<ThreadResult> fetchActives() =>
      _datastore.thread.fetchActives(_guildId!.value);

  @override
  Future<Map<Snowflake, PublicThreadChannel>> fetchPublicArchived() =>
      _datastore.thread.fetchPublicArchived(_channelId!.value);

  @override
  Future<Map<Snowflake, PrivateThreadChannel>> fetchPrivateArchived() =>
      _datastore.thread.fetchPrivateArchived(_channelId!.value);

  @override
  Future<T> createWithoutMessage<T extends ThreadChannel>(
    ThreadChannelBuilder builder,
  ) => _datastore.thread.createWithoutMessage<T>(
    _guildId!.value,
    _channelId!.value,
    builder,
  );
}
