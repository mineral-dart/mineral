import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class MemberVoice(
  final Member _member, {
  required final EntityContext _ctx,
}) {
  MemberPartContract get _memberMethods => _ctx.datastore.member;

  /// Move the member to a different voice channel.
  ///
  /// ```dart
  /// await member.voice.move(channelId, reason: 'Testing');
  /// ```
  Future<Member> move(Object channelId, {String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'channel_id': Snowflake.parse(channelId)},
      reason: reason,
    );
  }

  /// Disconnect the member from the voice channel.
  ///
  /// ```dart
  /// await member.voice.disconnect(reason: 'Testing');
  /// ```
  Future<Member> disconnect({String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'channel_id': null},
      reason: reason,
    );
  }

  /// Mute the member.
  ///
  /// ```dart
  /// await member.voice.mute(reason: 'Testing');
  /// ```
  Future<Member> mute({String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'mute': true},
      reason: reason,
    );
  }

  /// Unmute the member.
  ///
  /// ```dart
  /// await member.voice.unMute(reason: 'Testing');
  /// ```
  Future<Member> unMute({String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'mute': false},
      reason: reason,
    );
  }

  /// Deafen the member.
  ///
  /// ```dart
  /// await member.voice.deafen(reason: 'Testing');
  /// ```
  Future<Member> deafen({String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'deaf': true},
      reason: reason,
    );
  }

  /// UnDeafen the member.
  ///
  /// ```dart
  /// await member.voice.unDeafen(reason: 'Testing');
  /// ```
  Future<Member> unDeafen({String? reason}) async {
    return _memberMethods.update(
      guildId: _member.guildId.value,
      memberId: _member.id.value,
      payload: {'deaf': false},
      reason: reason,
    );
  }
}
