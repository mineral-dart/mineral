import 'package:mineral/api.dart';

final class GuildVoiceChannel(@override final ChannelProperties properties)
    extends GuildChannel
    with GuildChannelEdits<GuildVoiceChannel>
    implements MessageChannel {
  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  ThreadsManager get threads => properties.threads;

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

  Future<GuildVoiceChannel> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory<GuildVoiceChannel>(categoryId, reason: reason);

  Future<GuildVoiceChannel> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw<GuildVoiceChannel>(nsfw, reason: reason);

  Future<GuildVoiceChannel> setRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setRateLimitPerUser<GuildVoiceChannel>(value, reason: reason);

  Future<GuildVoiceChannel> setBitrate(int bitrate, {String? reason}) =>
      methods.setBitrate<GuildVoiceChannel>(bitrate, reason: reason);

  Future<GuildVoiceChannel> setUserLimit(int userLimit, {String? reason}) =>
      methods.setUserLimit<GuildVoiceChannel>(userLimit, reason: reason);

  Future<GuildVoiceChannel> setRtcRegion(String rtcRegion, {String? reason}) =>
      methods.setRtcRegion<GuildVoiceChannel>(rtcRegion, reason: reason);

  Future<GuildVoiceChannel> setVideoQuality(
    VideoQuality quality, {
    String? reason,
  }) => methods.setVideoQuality<GuildVoiceChannel>(quality, reason: reason);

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
