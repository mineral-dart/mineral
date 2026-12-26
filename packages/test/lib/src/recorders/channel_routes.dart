import '../data_store/seed_store.dart';
import '../payloads/test_payloads.dart';
import 'bot_actions.dart';
import 'recorded_action.dart';
import 'rest_answer.dart';

const int _unknownChannel = 10003;

/// Creation, edition, deletion, permission overwrites and thread members of
/// channels. The channels stay in the [SeedStore] so later `GET`s see them.
final class ChannelRoutes {
  final BotActions _actions;
  final SeedStore _data;

  ChannelRoutes(this._actions, this._data);

  RestAnswer? answer(
    String method,
    List<String> segments,
    Map<String, dynamic> body,
    String? reason,
  ) {
    return switch ((method, segments)) {
      ('POST', ['guilds', final guild, 'channels']) => _create(
        guild,
        body,
        reason,
      ),
      ('GET', ['guilds', final guild, 'channels']) => RestAnswer.ok(
        _data.channelJsonsOf(guild),
      ),
      ('GET', ['channels', final channel]) => _get(channel),
      ('PATCH', ['channels', final channel]) => _update(channel, body, reason),
      ('DELETE', ['channels', final channel]) => _delete(channel, reason),
      ('PUT', ['channels', final channel, 'permissions', final target]) =>
        _setOverwrite(channel, target, body),
      ('DELETE', ['channels', final channel, 'permissions', final target]) =>
        _removeOverwrite(channel, target),
      ('PUT', ['channels', final channel, 'thread-members', final user]) =>
        _threadMember(ThreadMemberAdded(channelId: channel, userId: user)),
      ('DELETE', ['channels', final channel, 'thread-members', final user]) =>
        _threadMember(ThreadMemberRemoved(channelId: channel, userId: user)),
      _ => null,
    };
  }

  RestAnswer _create(
    String guildId,
    Map<String, dynamic> body,
    String? reason,
  ) {
    final channel = <String, dynamic>{
      'id': generateId(),
      'guild_id': guildId,
      'type': 0,
      'name': '',
      'position': 0,
      'topic': null,
      'nsfw': false,
      'parent_id': null,
      'last_message_id': null,
      'rate_limit_per_user': 0,
      'flags': 0,
      ...body,
      'permission_overwrites': _overwrites(body['permission_overwrites']),
    };
    _data.storeChannel(channel);
    _actions.record(
      ChannelCreated(
        guildId: guildId,
        channelId: channel['id'] as String,
        name: body['name'] as String?,
        type: body['type'] as int?,
        parentId: body['parent_id'] as String?,
        permissionOverwrites: _rawMaps(body['permission_overwrites']),
        reason: reason,
      ),
    );
    return RestAnswer.ok(channel);
  }

  RestAnswer _get(String channelId) {
    final channel = _data.channelJson(channelId);
    return channel == null ? _unknown() : RestAnswer.ok(channel);
  }

  RestAnswer _update(
    String channelId,
    Map<String, dynamic> body,
    String? reason,
  ) {
    final current = _data.channelJson(channelId);
    if (current == null) {
      return _unknown();
    }
    final merged = <String, dynamic>{
      ...current,
      ...body,
      if (body.containsKey('permission_overwrites'))
        'permission_overwrites': _overwrites(body['permission_overwrites']),
    };
    _data.storeChannel(merged);
    _actions.record(
      ChannelUpdated(channelId: channelId, changes: body, reason: reason),
    );
    return RestAnswer.ok(merged);
  }

  RestAnswer _delete(String channelId, String? reason) {
    final removed = _data.removeChannel(channelId);
    _actions.record(ChannelDeleted(channelId: channelId, reason: reason));
    return RestAnswer.ok(removed ?? const <String, dynamic>{});
  }

  RestAnswer _setOverwrite(
    String channelId,
    String targetId,
    Map<String, dynamic> body,
  ) {
    final type = body['type'] as int? ?? 0;
    final allow = '${body['allow'] ?? 0}';
    final deny = '${body['deny'] ?? 0}';
    _editOverwrites(
      channelId,
      (list) => [
        ...list.where((o) => o['id'] != targetId),
        {'id': targetId, 'type': type, 'allow': allow, 'deny': deny},
      ],
    );
    _actions.record(
      ChannelPermissionSet(
        channelId: channelId,
        targetId: targetId,
        type: type,
        allow: allow,
        deny: deny,
      ),
    );
    return const RestAnswer.ok(<String, dynamic>{});
  }

  RestAnswer _removeOverwrite(String channelId, String targetId) {
    _editOverwrites(
      channelId,
      (list) => list.where((o) => o['id'] != targetId).toList(),
    );
    _actions.record(
      ChannelPermissionRemoved(channelId: channelId, targetId: targetId),
    );
    return const RestAnswer.ok(<String, dynamic>{});
  }

  RestAnswer _threadMember(ThreadMemberChange change) {
    _actions.record(change);
    return const RestAnswer.ok(<String, dynamic>{});
  }

  void _editOverwrites(
    String channelId,
    List<Map<String, dynamic>> Function(List<Map<String, dynamic>>) edit,
  ) {
    final channel = _data.channelJson(channelId);
    if (channel == null) {
      return;
    }
    _data.storeChannel({
      ...channel,
      'permission_overwrites': edit(_rawMaps(channel['permission_overwrites'])),
    });
  }

  List<Map<String, dynamic>> _overwrites(Object? raw) => [
    for (final overwrite in _rawMaps(raw))
      {
        ...overwrite,
        'allow': '${overwrite['allow'] ?? 0}',
        'deny': '${overwrite['deny'] ?? 0}',
      },
  ];

  List<Map<String, dynamic>> _rawMaps(Object? raw) => raw is List
      ? [for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e)]
      : const [];

  RestAnswer _unknown() =>
      RestAnswer.notFound('Unknown Channel', _unknownChannel);
}
