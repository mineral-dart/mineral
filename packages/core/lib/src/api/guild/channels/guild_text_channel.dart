import 'package:mineral/api.dart';

final class GuildTextChannel(@override final ChannelProperties properties)
    extends GuildChannel
    with GuildChannelEdits<GuildTextChannel>
    implements MessageChannel {
  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  String? get description => properties.description;

  ThreadsManager get threads => properties.threads;

  this {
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

  Future<GuildTextChannel> setDescription(
    String description, {
    String? reason,
  }) => methods.setDescription<GuildTextChannel>(description, reason: reason);

  Future<GuildTextChannel> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory<GuildTextChannel>(categoryId, reason: reason);

  Future<GuildTextChannel> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw<GuildTextChannel>(nsfw, reason: reason);

  Future<GuildTextChannel> setRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setRateLimitPerUser<GuildTextChannel>(value, reason: reason);

  Future<GuildTextChannel> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setDefaultAutoArchiveDuration<GuildTextChannel>(
    value,
    reason: reason,
  );

  Future<GuildTextChannel> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setDefaultThreadRateLimitPerUser<GuildTextChannel>(
    value,
    reason: reason,
  );

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: properties.guildId, builder: builder);

  Future<T> sendPoll<T extends Message>(Poll poll) => methods.sendPoll<T>(poll);
}
