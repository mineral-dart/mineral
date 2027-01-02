import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/serializer.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/serializer_round_trip.dart';

typedef _Json = Map<String, dynamic>;

const _guild = '100000000000000001';
const _user = '200000000000000001';
const _otherUser = '200000000000000002';
const _channel = '300000000000000001';
const _role = '500000000000000001';
const _otherRole = '500000000000000002';
const _thirdRole = '500000000000000003';
const _message = '600000000000000001';

_Json _guildJson() => {
  'id': _guild,
  'name': 'crew',
  'owner_id': _user,
  'description': 'a guild',
  'icon': 'abcdef',
  'features': ['COMMUNITY', 'NEWS'],
  'afk_channel_id': null,
  'afk_timeout': 300,
  'system_channel_id': _channel,
  'verification_level': 0,
  'default_message_notifications': 0,
  'explicit_content_filter': 0,
  'mfa_level': 0,
  'system_channel_flags': 0,
  'premium_tier': 0,
  'premium_progress_bar_enabled': false,
  'preferred_locale': 'en-US',
  'nsfw_level': 0,
};

_Json _roleJson() => {
  'id': _role,
  'guild_id': _guild,
  'name': 'staff',
  'color': 255,
  'colors': {
    'primary_color': 255,
    'secondary_color': null,
    'tertiary_color': null,
  },
  'hoist': false,
  'position': 1,
  'permissions': '1024',
  'managed': false,
  'mentionable': false,
  'flags': 0,
};

_Json _overwrite(String allow) => {
  'id': _role,
  'type': 0,
  'allow': allow,
  'deny': '0',
};

_Json _textJson() => {
  'id': _channel,
  'type': 0,
  'guild_id': _guild,
  'name': 'general',
  'topic': 'hello',
  'position': 2,
  'nsfw': false,
  'rate_limit_per_user': 0,
  'permission_overwrites': [_overwrite('1024')],
};

_Json _voiceJson() => {
  'id': _channel,
  'type': 2,
  'guild_id': _guild,
  'name': 'lounge',
  'position': 3,
  'bitrate': 64000,
  'user_limit': 10,
  'permission_overwrites': [_overwrite('1024')],
};

_Json _threadJson() => {
  'id': _channel,
  'type': 11,
  'guild_id': _guild,
  'parent_id': '300000000000000009',
  'owner_id': _user,
  'name': 'a thread',
  'thread_metadata': {
    'archived': false,
    'archive_timestamp': '2024-01-01T00:00:00.000Z',
    'auto_archive_duration': 1440,
    'locked': false,
  },
};

_Json _userJson({String id = _user, int flags = 0}) => {
  'id': id,
  'username': 'alice',
  'discriminator': '0',
  'avatar': 'a1b2',
  'global_name': 'Alice',
  'public_flags': flags,
  'flags': flags,
};

_Json _memberJson({
  List<String> roles = const [_role, _otherRole],
  String? nick = 'ali',
  int flags = 0,
  String? until,
}) => {
  'guild_id': _guild,
  'user': _userJson(),
  'nick': nick,
  'roles': roles,
  'joined_at': '2024-01-01T00:00:00.000Z',
  'communication_disabled_until': until,
  'deaf': false,
  'mute': false,
  'flags': flags,
};

_Json _messageJson({
  String content = 'hello',
  String fieldValue = 'one',
  String? editedAt,
}) => {
  'id': _message,
  'type': 0,
  'channel_id': _channel,
  'guild_id': _guild,
  'author': _userJson(),
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
  'edited_timestamp': editedAt,
  'embeds': [
    {
      'title': 'title',
      'type': 'rich',
      'color': 255,
      'fields': [
        {'name': 'field', 'value': fieldValue, 'inline': false},
      ],
    },
  ],
};

_Json _emojiJson({List<String> roles = const [_role]}) => {
  'id': '700000000000000001',
  'guild_id': _guild,
  'name': 'smile',
  'roles': roles,
  'animated': false,
};

_Json _ruleJson({
  List<String> exemptRoles = const [_role],
  int duration = 60,
}) => {
  'id': '900000000000000001',
  'guild_id': _guild,
  'name': 'no spam',
  'creator_id': _user,
  'event_type': 1,
  'trigger_type': 1,
  'trigger_metadata': {
    'keyword_filter': ['spam'],
  },
  'actions': [
    {
      'type': 2,
      'metadata': {'duration_seconds': duration},
    },
  ],
  'enabled': true,
  'exempt_roles': exemptRoles,
  'exempt_channels': <String>[],
};

_Json _eventJson({String location = 'here'}) => {
  'id': '110000000000000001',
  'guild_id': _guild,
  'name': 'party',
  'scheduled_start_time': '2024-01-01T00:00:00.000Z',
  'privacy_level': 2,
  'status': 1,
  'entity_type': 3,
  'entity_metadata': {'location': location},
};

_Json _with(_Json json, String key, Object? value) => {...json, key: value};

void _entity<T extends EntityEquality>(
  String label, {
  required SerializerContract<T> Function(FakeMarshaller) serializer,
  required _Json json,
  required _Json changed,
  required Map<String, _Json> nested,
  required _Json otherId,
  Future<void> Function(FakeMarshaller)? seed,
}) {
  group(label, () {
    late SerializerContract<T> serializers;

    setUp(() async {
      final marshaller = FakeMarshaller(cache: FakeCacheProvider());
      serializers = serializer(marshaller);
      await seed?.call(marshaller);
    });

    test('the same payload read twice has the same values', () async {
      final first = await roundTrip(serializers, json);
      final second = await roundTrip(serializers, json);

      expect(first.hasSameValues(second), isTrue);
      expect(second.hasSameValues(first), isTrue);
    });

    test('the payload stored in a cache gives the same values', () async {
      final normalized = await serializers.normalize(json);
      final stored = jsonDecode(jsonEncode(normalized)) as _Json;

      final direct = await serializers.serialize(normalized);
      final cached = await serializers.serialize(stored);

      expect(cached.hasSameValues(direct), isTrue);
    });

    test('a changed field has other values and stays equal', () async {
      final before = await roundTrip(serializers, json);
      final after = await roundTrip(serializers, changed);

      expect(after, before);
      expect(after.hashCode, before.hashCode);
      expect(after.hasSameValues(before), isFalse);
    });

    for (final MapEntry(key: name, value: payload) in nested.entries) {
      test('a changed $name has other values and stays equal', () async {
        final before = await roundTrip(serializers, json);
        final after = await roundTrip(serializers, payload);

        expect(after, before);
        expect(after.hasSameValues(before), isFalse);
      });
    }

    test('null and another id have other values', () async {
      final entity = await roundTrip(serializers, json);
      final other = await roundTrip(serializers, otherId);

      expect(entity.hasSameValues(null), isFalse);
      expect(entity.hasSameValues(other), isFalse);
      expect(entity.hasSameValues('other'), isFalse);
    });
  });
}

void main() {
  _entity<Role>(
    'Role',
    serializer: (m) => m.serializers.role,
    json: _roleJson(),
    changed: _with(_roleJson(), 'name', 'admin'),
    nested: {
      'permission': _with(_roleJson(), 'permissions', '8'),
      'color': _with(_roleJson(), 'color', 65280),
      'colors': _with(_roleJson(), 'colors', {
        'primary_color': 255,
        'secondary_color': 1,
        'tertiary_color': null,
      }),
    },
    otherId: _with(_roleJson(), 'id', _otherRole),
  );

  _entity<Guild>(
    'Guild',
    serializer: (m) => m.serializers.guild,
    json: _guildJson(),
    changed: _with(_guildJson(), 'name', 'team'),
    nested: {
      'setting': _with(_guildJson(), 'afk_timeout', 60),
      'feature': _with(_guildJson(), 'features', ['COMMUNITY']),
      'asset': _with(_guildJson(), 'icon', 'other'),
      'channel id': _with(_guildJson(), 'system_channel_id', null),
    },
    otherId: _with(_guildJson(), 'id', '100000000000000002'),
  );

  _entity<Channel>(
    'GuildTextChannel',
    serializer: (m) => m.serializers.channels,
    json: _textJson(),
    changed: _with(_textJson(), 'name', 'news'),
    nested: {
      'overwrite': _with(_textJson(), 'permission_overwrites', [
        _overwrite('2048'),
      ]),
      'overwrite list': _with(_textJson(), 'permission_overwrites', []),
    },
    otherId: _with(_textJson(), 'id', '300000000000000002'),
  );

  _entity<Channel>(
    'GuildVoiceChannel',
    serializer: (m) => m.serializers.channels,
    json: _voiceJson(),
    changed: _with(_voiceJson(), 'bitrate', 96000),
    nested: {
      'overwrite': _with(_voiceJson(), 'permission_overwrites', [
        _overwrite('2048'),
      ]),
    },
    otherId: _with(_voiceJson(), 'id', '300000000000000002'),
  );

  _entity<Channel>(
    'PublicThreadChannel',
    serializer: (m) => m.serializers.channels,
    json: _threadJson(),
    changed: _with(_threadJson(), 'name', 'renamed'),
    nested: {
      'metadata': _with(_threadJson(), 'thread_metadata', {
        'archived': true,
        'archive_timestamp': '2024-01-01T00:00:00.000Z',
        'auto_archive_duration': 1440,
        'locked': false,
      }),
    },
    otherId: _with(_threadJson(), 'id', '300000000000000002'),
  );

  _entity<Member>(
    'Member',
    serializer: (m) => m.serializers.member,
    json: _memberJson(),
    changed: _memberJson(nick: 'bob'),
    nested: {
      'role ids': _memberJson(roles: [_role, _thirdRole]),
      'fewer role ids': _memberJson(roles: [_role]),
      'flags': _memberJson(flags: 1),
    },
    otherId: {
      ..._memberJson(),
      'user': _userJson(id: _otherUser),
    },
  );

  _entity<User>(
    'User',
    serializer: (m) => m.serializers.user,
    json: _userJson(),
    changed: _with(_userJson(), 'username', 'bob'),
    nested: {
      'flags': _userJson(flags: 64),
      'avatar': _with(_userJson(), 'avatar', 'c3d4'),
    },
    otherId: _userJson(id: _otherUser),
  );

  _entity<Message>(
    'Message',
    serializer: (m) => m.serializers.message,
    json: _messageJson(),
    changed: _messageJson(content: 'bye'),
    nested: {
      'embed': _messageJson(fieldValue: 'two'),
      'edit date': _messageJson(editedAt: '2024-01-02T00:00:00.000Z'),
    },
    otherId: _with(_messageJson(), 'id', '600000000000000002'),
  );

  _entity<Emoji>(
    'Emoji',
    serializer: (m) => m.serializers.emojis,
    json: _emojiJson(),
    changed: _with(_emojiJson(), 'name', 'grin'),
    nested: {
      'role ids': _emojiJson(roles: [_otherRole]),
    },
    otherId: _with(_emojiJson(), 'id', '700000000000000002'),
    seed: (m) async {
      for (final id in [_role, _otherRole]) {
        await m.serializers.role.normalize(_with(_roleJson(), 'id', id));
      }
    },
  );

  _entity<AutoModerationRule>(
    'AutoModerationRule',
    serializer: (m) => m.serializers.rules,
    json: _ruleJson(),
    changed: _with(_ruleJson(), 'name', 'no links'),
    nested: {
      'exempt roles': _ruleJson(exemptRoles: [_otherRole]),
      'action': _ruleJson(duration: 120),
    },
    otherId: _with(_ruleJson(), 'id', '900000000000000002'),
  );

  _entity<GuildScheduledEvent>(
    'GuildScheduledEvent',
    serializer: (m) => m.serializers.scheduledEvent,
    json: _eventJson(),
    changed: _with(_eventJson(), 'name', 'meeting'),
    nested: {'metadata': _eventJson(location: 'there')},
    otherId: _with(_eventJson(), 'id', '110000000000000002'),
  );

  group('the order of what has none', () {
    late FakeMarshaller marshaller;

    setUp(() => marshaller = FakeMarshaller(cache: FakeCacheProvider()));

    test('the role ids of a member', () async {
      final first = await roundTrip(
        marshaller.serializers.member,
        _memberJson(),
      );
      final second = await roundTrip(
        marshaller.serializers.member,
        _memberJson(roles: [_otherRole, _role]),
      );

      expect(second.hasSameValues(first), isTrue);
    });

    test('the permission overwrites of a channel', () async {
      final overwrites = [
        _overwrite('1024'),
        {..._overwrite('2048'), 'id': _otherRole},
      ];
      final first = await roundTrip(
        marshaller.serializers.channels,
        _with(_textJson(), 'permission_overwrites', overwrites),
      );
      final second = await roundTrip(
        marshaller.serializers.channels,
        _with(
          _textJson(),
          'permission_overwrites',
          overwrites.reversed.toList(),
        ),
      );

      expect(second.hasSameValues(first), isTrue);
    });

    test('the fields of an embed keep theirs', () async {
      final fields = [
        {'name': 'a', 'value': '1', 'inline': false},
        {'name': 'b', 'value': '2', 'inline': false},
      ];
      _Json message(List<_Json> fields) => {
        ..._messageJson(),
        'embeds': [
          {'title': 'title', 'type': 'rich', 'fields': fields},
        ],
      };
      final first = await roundTrip(
        marshaller.serializers.message,
        message(fields),
      );
      final second = await roundTrip(
        marshaller.serializers.message,
        message(fields.reversed.toList()),
      );

      expect(second.hasSameValues(first), isFalse);
    });
  });

  group('the member exclusion', () {
    late FakeMarshaller marshaller;

    setUp(() => marshaller = FakeMarshaller(cache: FakeCacheProvider()));

    test('compares the stored date, not the one given by the clock', () async {
      final past = await roundTrip(
        marshaller.serializers.member,
        _memberJson(until: '2020-01-01T00:00:00.000Z'),
      );
      final otherPast = await roundTrip(
        marshaller.serializers.member,
        _memberJson(until: '2020-02-01T00:00:00.000Z'),
      );
      final samePast = await roundTrip(
        marshaller.serializers.member,
        _memberJson(until: '2020-01-01T00:00:00.000Z'),
      );

      expect(past.excludedUntil, isNull);
      expect(otherPast.excludedUntil, isNull);
      expect(past.hasSameValues(otherPast), isFalse);
      expect(past.hasSameValues(samePast), isTrue);
    });
  });

  group('the values without an identity', () {
    test('compare by value and hash the same', () {
      final first = ChannelPermissionOverwrite.role(
        Snowflake(_role),
        allow: [Permission.viewChannel, Permission.sendMessages],
      );
      final second = ChannelPermissionOverwrite.role(
        Snowflake(_role),
        allow: [Permission.sendMessages, Permission.viewChannel],
      );
      final other = ChannelPermissionOverwrite.role(
        Snowflake(_role),
        allow: [Permission.viewChannel],
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(other));
      expect({first, second, other}, hasLength(2));
    });

    test('are never equal to another type', () {
      expect(
        Color('#000000'),
        isNot(PartialApplication(id: Snowflake(_role), flags: 0)),
      );
      expect(Color('#ff0000'), Color.of(0xff0000));
      expect(Color('#ff0000'), isNot(Color('#00ff00')));
    });

    test('keep const constructors', () {
      const first = MessageEmbedProvider(name: 'a', url: null);
      const second = MessageEmbedProvider(name: 'a', url: null);

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
  });
}
