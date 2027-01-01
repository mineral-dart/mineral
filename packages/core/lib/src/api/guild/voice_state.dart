import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class VoiceState({
  required final EntityContext _ctx,
  required final Snowflake guildId,
  required final Snowflake? channelId,
  required final Snowflake userId,
  required final String? sessionId,
  required final bool isDeaf,
  required final bool isMute,
  required final bool isSelfDeaf,
  required final bool isSelfMute,
  required final bool hasSelfVideo,
  required final bool isSuppress,
  required final DateTime? requestToSpeakTimestamp,
}) {
  DataStoreContract get _datastore => _ctx.datastore;

  /// Get related [User]
  /// ```dart
  /// final user = await voiceState.resolveUser();
  /// ```
  Future<User> resolveUser({bool force = false}) async {
    return _datastore.user
        .get(userId.value, force: force)
        .orNotFound('user', userId);
  }

  /// Get related [Member]
  /// ```dart
  /// final member = await voiceState.resolveMember();
  /// ```
  Future<Member?> resolveMember({bool force = false}) =>
      _datastore.member.get(guildId.value, userId.value, force: force);

  /// Get related [GuildVoiceChannel]
  /// ```dart
  /// final channel = await voiceState.resolveChannel();
  /// ```
  Future<GuildVoiceChannel?> resolveChannel({bool force = false}) async {
    return switch (channelId) {
      Snowflake(:final value) => await _datastore.channel.get(
        value,
        force: force,
      ),
      _ => null,
    };
  }

  /// Get the [VoiceState] of the member inside [MemberVoiceManager].
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// ```
  ///
  /// You can `force` the update by setting the `force` parameter to `true` to override [CacheProviderContract] by the Discord APi Response.
  /// ```dart
  /// final voice = await member.resolveVoiceContext(force: force);
  /// ```
  Future<MemberVoiceManager> resolveVoiceContext({bool force = false}) async {
    final voiceState = await _datastore.member.getVoiceState(
      guildId.value,
      userId.value,
      force: force,
    );
    return MemberVoiceManager(guildId, userId, voiceState, ctx: _ctx);
  }

  Future<Guild> resolveServer({bool force = false}) {
    return _datastore.guild.getOrFail(guildId.value, force: force);
  }
}
