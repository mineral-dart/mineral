import 'package:mineral/api.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';

final class GuildTextChannel extends GuildChannel implements MessageChannel {
  @override
  final ChannelProperties properties;

  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  String? get description => properties.description;

  ThreadsManager get threads => properties.threads;

  /// Always `null` unless set manually; the parent is not attached on build.
  ///
  /// Use [resolveCategory] to fetch it from [categoryId].
  @Deprecated('Use resolveCategory() instead.')
  GuildCategoryChannel? category;

  GuildTextChannel(this.properties) {
    methods = ChannelMethods(
      properties.guildId!,
      properties.id,
      ctx: properties.ctx,
    );
    messages = MessageManager(
      properties.id,
      guildId: properties.guildId,
      ctx: properties.ctx,
    );
  }

  Future<void> setDescription(String description, {String? reason}) =>
      methods.setDescription(description, reason);

  Future<void> setCategory(String categoryId, {String? reason}) =>
      methods.setCategory(categoryId, reason);

  Future<void> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw(nsfw, reason);

  Future<void> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser(value, reason);

  Future<void> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setDefaultAutoArchiveDuration(value, reason);

  Future<void> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setDefaultThreadRateLimitPerUser(value, reason);

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: properties.guildId, builder: builder);

  Future<T> sendPoll<T extends Message>(Poll poll) => methods.sendPoll<T>(poll);
}
