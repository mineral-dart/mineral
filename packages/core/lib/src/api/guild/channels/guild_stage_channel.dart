import 'package:mineral/api.dart';

final class GuildStageChannel(@override final ChannelProperties properties)
    extends GuildChannel
    with GuildChannelEdits<GuildStageChannel>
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

  Future<GuildStageChannel> setDescription(
    String description, {
    String? reason,
  }) => methods.setDescription<GuildStageChannel>(description, reason: reason);

  Future<GuildStageChannel> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory<GuildStageChannel>(categoryId, reason: reason);

  Future<GuildStageChannel> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw<GuildStageChannel>(nsfw, reason: reason);

  Future<GuildStageChannel> setRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setRateLimitPerUser<GuildStageChannel>(value, reason: reason);

  Future<GuildStageChannel> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setDefaultAutoArchiveDuration<GuildStageChannel>(
    value,
    reason: reason,
  );

  Future<GuildStageChannel> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setDefaultThreadRateLimitPerUser<GuildStageChannel>(
    value,
    reason: reason,
  );

  /// Starts a new stage instance for this channel.
  Future<StageInstance> startStageInstance({
    required String topic,
    StagePrivacyLevel? privacyLevel,
    bool? sendStartNotification,
    Object? guildScheduledEventId,
    String? reason,
  }) => properties.ctx.datastore.stageInstance.create(
    channelId: properties.id.value,
    topic: topic,
    privacyLevel: privacyLevel,
    sendStartNotification: sendStartNotification,
    guildScheduledEventId: guildScheduledEventId,
    reason: reason,
  );

  /// Fetches the current stage instance for this channel, or `null` when no
  /// stage is live.
  Future<StageInstance?> fetchStageInstance() =>
      properties.ctx.datastore.stageInstance.get(properties.id.value);

  /// Updates the stage instance for this channel.
  Future<StageInstance> editStageInstance({
    String? topic,
    StagePrivacyLevel? privacyLevel,
    String? reason,
  }) => properties.ctx.datastore.stageInstance.update(
    channelId: properties.id.value,
    topic: topic,
    privacyLevel: privacyLevel,
    reason: reason,
  );

  /// Ends (deletes) the stage instance for this channel.
  Future<void> endStageInstance({String? reason}) => properties
      .ctx
      .datastore
      .stageInstance
      .delete(channelId: properties.id.value, reason: reason);

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: properties.guildId, builder: builder);
}
