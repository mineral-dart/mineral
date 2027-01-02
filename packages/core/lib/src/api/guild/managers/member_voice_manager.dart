import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class MemberVoiceManager(
  final Snowflake _guildId,
  final Snowflake _memberId,
  final VoiceState? _voiceState, {
  required final EntityContext _ctx,
}) {
  DataStoreContract get _datastore => _ctx.datastore;
  LoggerContract get _logger => _ctx.logger;

  /// Get if the [Member] is on a [VoiceChannel].
  bool get isOnVoiceChannel => _voiceState?.channelId != null;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get isMuted => _voiceState?.isMute;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get isSelfMuted => _voiceState?.isSelfMute;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get isDeafened => _voiceState?.isDeaf;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get isSelfDeafened => _voiceState?.isSelfDeaf;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get hasSelfVideo => _voiceState?.hasSelfVideo;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  bool? get isSuppressed => _voiceState?.isSuppress;

  /// Get the [GuildVoiceChannel] ID where the [Member] is.
  DateTime? get requestToSpeakTimestamp => _voiceState?.requestToSpeakTimestamp;

  Future<Member> _current() => _datastore.member
      .get(_guildId.value, _memberId.value)
      .orNotFound('member', _memberId);

  /// Mute the [Member]. Without a voice channel, nothing is sent and the
  /// current [Member] is returned.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.mute(reason: 'Testing');
  /// ```
  Future<Member> mute({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'mute': true},
    );
  }

  /// Unmute the [Member].
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.unMute(reason: 'Testing');
  /// ```
  Future<Member> unMute({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'mute': false},
    );
  }

  /// Toggle the [Member] mute status.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.toggleMute(reason: 'Testing');
  /// ```
  Future<Member> toggleMute({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'mute': !(isMuted ?? false)},
    );
  }

  /// Deafen the [Member].
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.deafen(reason: 'Testing');
  /// ```
  Future<Member> deafen({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'deaf': true},
    );
  }

  /// Set the [Member] mute status.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.setMute(true, reason: 'Testing');
  /// ```
  Future<Member> setMute(bool value, {String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'mute': value},
    );
  }

  /// Un-deafen the [Member].
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.unDeafen(reason: 'Testing');
  /// ```
  Future<Member> unDeafen({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'deaf': false},
    );
  }

  /// Toggle the [Member] deafen status.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.toggleDeafen(reason: 'Testing');
  /// ```
  Future<Member> toggleDeafen({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'deaf': !(isDeafened ?? false)},
    );
  }

  /// Set the [Member] deafen status.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.setDeafen(true, reason: 'Testing');
  /// ```
  Future<Member> setDeafen(bool value, {String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'deaf': value},
    );
  }

  /// Update the current [VoiceState] with multiple properties.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.update(
  ///   mute: true,
  ///   deafen: true,
  ///   channelId: '1284803626270855197',
  ///   reason: 'Testing'
  /// );
  /// ```
  Future<Member> update({
    bool? mute,
    bool? deafen,
    Object? channelId,
    String? reason,
  }) async {
    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {
        'mute': ?mute,
        'deaf': ?deafen,
        'channel_id': ?Snowflake.nullable(channelId),
      },
    );
  }

  /// Move the [Member] to a different voice channel.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.move('1163041637497307176', reason: 'Testing');
  /// ```
  Future<Member> move(Object channelId, {String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'channel_id': Snowflake.parse(channelId)},
    );
  }

  /// Disconnect the [Member] from the voice channel.
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// await voice.disconnect(reason: 'Testing');
  /// ```
  Future<Member> disconnect({String? reason}) async {
    if (_voiceState?.channelId == null) {
      _logger.warn('Member is not on a voice channel.');
      return _current();
    }

    return _datastore.member.update(
      guildId: _guildId.value,
      memberId: _memberId.value,
      reason: reason,
      payload: {'channel_id': null},
    );
  }
}
