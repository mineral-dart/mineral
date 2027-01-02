import 'package:mineral/api.dart';

final class GuildAnnouncementChannel(
  @override final ChannelProperties properties,
) extends GuildChannel
    with GuildChannelEdits<GuildAnnouncementChannel>
    implements MessageChannel {
  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  String? get description => properties.description;

  bool get isNsfw => properties.nsfw;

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

  Future<GuildAnnouncementChannel> setDescription(
    String description, {
    String? reason,
  }) => methods.setDescription<GuildAnnouncementChannel>(
    description,
    reason: reason,
  );

  Future<GuildAnnouncementChannel> setCategory(
    Object categoryId, {
    String? reason,
  }) =>
      methods.setCategory<GuildAnnouncementChannel>(categoryId, reason: reason);

  Future<GuildAnnouncementChannel> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw<GuildAnnouncementChannel>(nsfw, reason: reason);

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: properties.guildId, builder: builder);

  Future<T> sendPoll<T extends Message>(Poll poll) => methods.sendPoll<T>(poll);
}
