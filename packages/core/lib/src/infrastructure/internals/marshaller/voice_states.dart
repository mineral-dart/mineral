/// The voice state of every member in a voice channel, by guild.
///
/// Discord sends all of them with `GUILD_CREATE` and then every change, so they
/// stay in memory: a cache would drop them while the member is still connected.
///
/// Every method is synchronous, so that two updates received together cannot
/// both read the same previous state.
final class VoiceStates {
  final Map<String, Map<String, Map<String, dynamic>>> _guilds = {};

  /// Keeps the fields Mineral reads, without the member Discord joins to them.
  static Map<String, dynamic> trim(Map<String, dynamic> json) => {
    'guild_id': json['guild_id'],
    'channel_id': json['channel_id'],
    'user_id': json['user_id'],
    'session_id': json['session_id'],
    'deaf': json['deaf'],
    'mute': json['mute'],
    'self_deaf': json['self_deaf'],
    'self_mute': json['self_mute'],
    'self_video': json['self_video'],
    'suppress': json['suppress'],
    'request_to_speak_timestamp': json['request_to_speak_timestamp'],
  };

  Map<String, dynamic>? of(Object guildId, Object userId) =>
      _guilds['$guildId']?['$userId'];

  List<Map<String, dynamic>> inChannel(Object guildId, Object channelId) => [
    for (final state
        in _guilds['$guildId']?.values ?? const <Map<String, dynamic>>[])
      if ('${state['channel_id']}' == '$channelId') state,
  ];

  /// Replaces the states of a guild with those of a `GUILD_CREATE`.
  void setGuild(Object guildId, Iterable<Map<String, dynamic>> states) {
    _guilds['$guildId'] = {
      for (final state in states)
        '${state['user_id']}': trim({...state, 'guild_id': guildId}),
    };
  }

  /// Applies a `VOICE_STATE_UPDATE`. A state without a channel is a departure.
  ({Map<String, dynamic>? before, Map<String, dynamic> after}) update(
    Map<String, dynamic> payload,
  ) {
    final states = _guilds.putIfAbsent('${payload['guild_id']}', () => {});
    final userId = '${payload['user_id']}';
    final before = states.remove(userId);
    final after = trim(payload);

    if (after['channel_id'] != null) {
      states[userId] = after;
    }

    return (before: before, after: after);
  }

  void removeGuild(Object guildId) => _guilds.remove('$guildId');
}
