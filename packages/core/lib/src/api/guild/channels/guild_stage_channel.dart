import 'package:mineral/api.dart';

final class GuildStageChannel(@override final ChannelProperties properties)
    extends GuildChannel
    implements MessageChannel {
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

  Future<void> setDescription(String description, {String? reason}) =>
      methods.setDescription(description, reason: reason);

  Future<void> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory(categoryId, reason: reason);

  Future<void> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw(nsfw, reason: reason);

  Future<void> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser(value, reason: reason);

  Future<void> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setDefaultAutoArchiveDuration(value, reason: reason);

  Future<void> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setDefaultThreadRateLimitPerUser(value, reason: reason);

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
