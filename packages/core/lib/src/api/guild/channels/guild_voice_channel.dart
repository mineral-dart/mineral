import 'package:mineral/api.dart';

final class GuildVoiceChannel(@override final ChannelProperties properties)
    extends GuildChannel
    implements MessageChannel {
  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  ThreadsManager get threads => properties.threads;

  /// Always `null` unless set manually; the parent is not attached on build.
  ///
  /// Use [resolveCategory] to fetch it from [categoryId].
  @Deprecated('Use resolveCategory() instead.')
  GuildCategoryChannel? category;

  late final List<VoiceState> members;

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

  Future<void> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory(categoryId, reason: reason);

  Future<void> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw(nsfw, reason: reason);

  Future<void> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser(value, reason: reason);

  Future<void> setBitrate(int bitrate, {String? reason}) =>
      methods.setBitrate(bitrate, reason: reason);

  Future<void> setUserLimit(int userLimit, {String? reason}) =>
      methods.setUserLimit(userLimit, reason: reason);

  Future<void> setRtcRegion(String rtcRegion, {String? reason}) =>
      methods.setRtcRegion(rtcRegion, reason: reason);

  Future<void> setVideoQuality(VideoQuality quality, {String? reason}) =>
      methods.setVideoQuality(quality, reason: reason);

  /// Set the status of this voice channel, or clear it with `null`.
  ///
  /// Throws an [ArgumentError] when [status] exceeds 500 characters.
  Future<void> setStatus(String? status, {String? reason}) => properties
      .ctx
      .datastore
      .channel
      .setVoiceStatus(properties.id.value, status, reason: reason);

  /// Send a soundboard sound to this voice channel.
  ///
  /// The bot must already be connected to the voice channel, otherwise
  /// Discord rejects the request. Mineral core does not join voice channels
  /// (it never sends gateway opcode 4); voice connections belong to the
  /// future `mineral_voice` package.
  ///
  /// ```dart
  /// await voiceChannel.sendSoundboardSound(soundId);
  /// ```
  Future<void> sendSoundboardSound(Object soundId, {Object? sourceGuildId}) =>
      properties.ctx.datastore.soundboard.sendToChannel(
        properties.id.value,
        soundId: soundId,
        sourceGuildId: sourceGuildId,
      );

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: properties.guildId, builder: builder);
}
