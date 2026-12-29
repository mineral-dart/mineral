import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_http_client.dart';
import 'helpers/packet_harness.dart';

const _guild = '100000000000000001';
const _user = '200000000000000001';
const _newUser = '200000000000000002';
const _channel = '300000000000000001';
const _newChannel = '300000000000000002';
const _thread = '400000000000000001';
const _role = '500000000000000001';
const _newRole = '500000000000000002';
const _message = '600000000000000001';
const _otherMessage = '600000000000000002';
const _newMessage = '600000000000000003';
const _emoji = '700000000000000001';
const _newEmoji = '700000000000000002';
const _sticker = '800000000000000001';
const _newSticker = '800000000000000002';
const _rule = '900000000000000001';
const _newRule = '900000000000000002';
const _event = '110000000000000001';
const _newEvent = '110000000000000002';

typedef _Json = Map<String, dynamic>;

_Json _guildJson(String name) => {
  'id': _guild,
  'name': name,
  'owner_id': _user,
  'features': <String>[],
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

_Json _userJson(String id, String name) => {
  'id': id,
  'username': name,
  'discriminator': '0',
  'avatar': null,
  'global_name': null,
};

_Json _memberJson(String id, String nick) => {
  'guild_id': _guild,
  'user': _userJson(id, 'alice'),
  'nick': nick,
  'roles': <String>[],
  'joined_at': '2024-01-01T00:00:00.000Z',
  'deaf': false,
  'mute': false,
  'flags': 0,
};

_Json _channelJson(String id, String name) => {
  'id': id,
  'type': 0,
  'guild_id': _guild,
  'name': name,
  'position': 0,
  'permission_overwrites': <dynamic>[],
};

_Json _threadJson(String name) => {
  'id': _thread,
  'type': 11,
  'guild_id': _guild,
  'parent_id': _channel,
  'owner_id': _user,
  'name': name,
  'thread_metadata': {
    'archived': false,
    'archive_timestamp': '2024-01-01T00:00:00.000Z',
    'auto_archive_duration': 1440,
    'locked': false,
  },
};

_Json _roleJson(String id, String name) => {
  'id': id,
  'name': name,
  'color': 0,
  'hoist': false,
  'position': 1,
  'permissions': '0',
  'managed': false,
  'mentionable': false,
  'flags': 0,
};

_Json _messageJson(String id, String content, {int type = 0}) => {
  'id': id,
  'type': type,
  'channel_id': _channel,
  'guild_id': _guild,
  'author': _userJson(_user, 'alice'),
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
};

_Json _emojiJson(String id, String name) => {
  'id': id,
  'name': name,
  'roles': <String>[],
};

_Json _stickerJson(String id, String name) => {
  'id': id,
  'guild_id': _guild,
  'name': name,
  'type': 2,
  'format_type': 1,
};

_Json _ruleJson(String id, String name) => {
  'id': id,
  'guild_id': _guild,
  'name': name,
  'creator_id': _user,
  'event_type': 1,
  'trigger_type': 1,
  'trigger_metadata': <String, dynamic>{},
  'actions': <dynamic>[],
  'enabled': true,
  'exempt_roles': <String>[],
  'exempt_channels': <String>[],
};

_Json _eventJson(String id, String name) => {
  'id': id,
  'guild_id': _guild,
  'name': name,
  'scheduled_start_time': '2024-01-01T00:00:00.000Z',
  'privacy_level': 2,
  'status': 1,
  'entity_type': 2,
};

final class _Case {
  final String description;
  final PacketType type;
  final _Json payload;
  final Map<String, _Json> written;
  final Set<String> removed;

  const _Case(
    this.description,
    this.type,
    this.payload, {
    this.written = const {},
    this.removed = const {},
  });
}

final _cases = [
  _Case(
    'stores the created rule',
    PacketType.autoModerationRuleCreate,
    _ruleJson(_newRule, 'new'),
    written: {
      'guild/$_guild/rules/$_newRule': {'name': 'new'},
    },
  ),
  _Case(
    'stores the updated rule',
    PacketType.autoModerationRuleUpdate,
    _ruleJson(_rule, 'new'),
    written: {
      'guild/$_guild/rules/$_rule': {'name': 'new'},
    },
  ),
  _Case(
    'removes the deleted rule',
    PacketType.autoModerationRuleDelete,
    _ruleJson(_rule, 'old'),
    removed: {'guild/$_guild/rules/$_rule'},
  ),
  _Case(
    'stores the created channel',
    PacketType.channelCreate,
    _channelJson(_newChannel, 'new'),
    written: {
      'channels/$_newChannel': {'name': 'new'},
    },
  ),
  _Case(
    'stores the updated channel',
    PacketType.channelUpdate,
    _channelJson(_channel, 'new'),
    written: {
      'channels/$_channel': {'name': 'new'},
    },
  ),
  _Case(
    'removes the deleted channel',
    PacketType.channelDelete,
    _channelJson(_channel, 'old'),
    removed: {'channels/$_channel'},
  ),
  _Case(
    'removes the banned member',
    PacketType.guildBanAdd,
    {'guild_id': _guild, 'user': _userJson(_user, 'alice')},
    removed: {'guild/$_guild/members/$_user'},
  ),
  _Case(
    'removes the member of an unbanned user',
    PacketType.guildBanRemove,
    {'guild_id': _guild, 'user': _userJson(_user, 'alice')},
    removed: {'guild/$_guild/members/$_user'},
  ),
  _Case(
    'stores the updated guild',
    PacketType.guildUpdate,
    _guildJson('new'),
    written: {
      'guild/$_guild': {'name': 'new'},
    },
  ),
  _Case(
    'removes the deleted guild',
    PacketType.guildDelete,
    {'id': _guild, 'unavailable': false},
    removed: {'guild/$_guild'},
  ),
  _Case(
    'replaces the guild emojis',
    PacketType.guildEmojisUpdate,
    {
      'guild_id': _guild,
      'emojis': [_emojiJson(_newEmoji, 'new')],
    },
    written: {
      'guild/$_guild/emojis/$_newEmoji': {'name': 'new'},
      'guild/$_guild/emojis/index': {
        'keys': ['guild/$_guild/emojis/$_newEmoji'],
      },
    },
  ),
  _Case(
    'replaces the guild stickers',
    PacketType.guildStickersUpdate,
    {
      'guild_id': _guild,
      'stickers': [_stickerJson(_newSticker, 'new')],
    },
    written: {
      'guild/$_guild/stickers/$_newSticker': {'name': 'new'},
      'guild/$_guild/stickers/index': {
        'keys': ['guild/$_guild/stickers/$_newSticker'],
      },
    },
  ),
  _Case(
    'stores the new member',
    PacketType.guildMemberAdd,
    _memberJson(_newUser, 'new'),
    written: {
      'guild/$_guild/members/$_newUser': {'nickname': 'new'},
    },
  ),
  _Case(
    'stores the updated member',
    PacketType.guildMemberUpdate,
    _memberJson(_user, 'new'),
    written: {
      'guild/$_guild/members/$_user': {'nickname': 'new'},
    },
  ),
  _Case(
    'removes the member who left',
    PacketType.guildMemberRemove,
    {'guild_id': _guild, 'user': _userJson(_user, 'alice')},
    removed: {'guild/$_guild/members/$_user'},
  ),
  _Case(
    'stores the created role',
    PacketType.guildRoleCreate,
    {'guild_id': _guild, 'role': _roleJson(_newRole, 'new')},
    written: {
      'guild/$_guild/roles/$_newRole': {'name': 'new', 'guild_id': _guild},
    },
  ),
  _Case(
    'stores the updated role',
    PacketType.guildRoleUpdate,
    {'guild_id': _guild, 'role': _roleJson(_role, 'new')},
    written: {
      'guild/$_guild/roles/$_role': {'name': 'new', 'guild_id': _guild},
    },
  ),
  _Case(
    'removes the deleted role',
    PacketType.guildRoleDelete,
    {'guild_id': _guild, 'role_id': _role},
    removed: {'guild/$_guild/roles/$_role'},
  ),
  _Case(
    'stores the created scheduled event',
    PacketType.guildScheduledEventCreate,
    _eventJson(_newEvent, 'new'),
    written: {
      'guild/$_guild/scheduled-events/$_newEvent': {'name': 'new'},
    },
  ),
  _Case(
    'stores the updated scheduled event',
    PacketType.guildScheduledEventUpdate,
    _eventJson(_event, 'new'),
    written: {
      'guild/$_guild/scheduled-events/$_event': {'name': 'new'},
    },
  ),
  _Case(
    'removes the deleted scheduled event',
    PacketType.guildScheduledEventDelete,
    _eventJson(_event, 'old'),
    removed: {'guild/$_guild/scheduled-events/$_event'},
  ),
  _Case(
    'stores the created invite',
    PacketType.inviteCreate,
    {
      'code': 'abc',
      'guild_id': _guild,
      'channel_id': _channel,
      'created_at': '2024-01-01T00:00:00.000Z',
      'max_age': 0,
      'max_uses': 5,
      'temporary': false,
    },
    written: {
      'invites/abc': {'maxUses': 5},
    },
  ),
  _Case(
    'stores the created message',
    PacketType.messageCreate,
    _messageJson(_newMessage, 'new'),
    written: {
      'channels/$_channel/messages/$_newMessage': {'content': 'new'},
    },
  ),
  _Case(
    'ignores a system message',
    PacketType.messageCreate,
    _messageJson(_newMessage, 'new', type: 7),
  ),
  _Case(
    'stores the updated message',
    PacketType.messageUpdate,
    _messageJson(_message, 'new'),
    written: {
      'channels/$_channel/messages/$_message': {'content': 'new'},
    },
  ),
  _Case(
    'removes the deleted message',
    PacketType.messageDelete,
    {'id': _message, 'channel_id': _channel, 'guild_id': _guild},
    removed: {'channels/$_channel/messages/$_message'},
  ),
  _Case(
    'removes every deleted message',
    PacketType.messageDeleteBulk,
    {
      'ids': [_message, _otherMessage],
      'channel_id': _channel,
      'guild_id': _guild,
    },
    removed: {
      'channels/$_channel/messages/$_message',
      'channels/$_channel/messages/$_otherMessage',
    },
  ),
  _Case(
    'stores the created thread',
    PacketType.threadCreate,
    _threadJson('new'),
    written: {
      'channels/$_thread': {'name': 'new'},
    },
  ),
  _Case(
    'stores the updated thread',
    PacketType.threadUpdate,
    _threadJson('new'),
    written: {
      'channels/$_thread': {'name': 'new'},
    },
  ),
  _Case(
    'removes the deleted thread',
    PacketType.threadDelete,
    {'id': _thread, 'guild_id': _guild, 'parent_id': _channel, 'type': 11},
    removed: {'channels/$_thread'},
  ),
  _Case(
    'stores the synced threads',
    PacketType.threadListSync,
    {
      'guild_id': _guild,
      'threads': [_threadJson('new')],
      'members': <dynamic>[],
    },
    written: {
      'channels/$_thread': {'name': 'new'},
    },
  ),
  _Case(
    'stores the updated user',
    PacketType.userUpdate,
    _userJson(_user, 'new'),
    written: {
      'users/$_user': {'username': 'new'},
    },
  ),
];

final class _MemberUpdate extends GuildMemberUpdateEvent {
  final List<String?> nicknames;

  _MemberUpdate(this.nicknames);

  @override
  void handle(Guild guild, Member? before, Member after) =>
      nicknames.addAll([before?.nickname, after.nickname]);
}

Future<void> _seed(PacketHarness bot) async {
  final serializers = bot.marshaller.serializers;
  await serializers.guild.normalize(_guildJson('old'));
  await serializers.user.normalize(_userJson(_user, 'old'));
  await serializers.member.normalize(_memberJson(_user, 'old'));
  await serializers.channels.normalize(_channelJson(_channel, 'old'));
  await serializers.role.normalize({
    ..._roleJson(_role, 'old'),
    'guild_id': _guild,
  });
  await serializers.message.normalize(_messageJson(_message, 'old'));
  await serializers.message.normalize(_messageJson(_otherMessage, 'old'));
  await serializers.emojis.normalize({
    ..._emojiJson(_emoji, 'old'),
    'guild_id': _guild,
  });
  await serializers.sticker.normalize(_stickerJson(_sticker, 'old'));
  await serializers.rules.normalize(_ruleJson(_rule, 'old'));
  await serializers.scheduledEvent.normalize(_eventJson(_event, 'old'));
  await serializers.channels.normalize(_threadJson('old'));
}

_Json _copy(_Json store) => jsonDecode(jsonEncode(store)) as _Json;

void _expectStore(_Case scenario, _Json before, _Json after) {
  expect(
    after.keys.toSet(),
    before.keys
        .toSet()
        .union(scenario.written.keys.toSet())
        .difference(scenario.removed),
  );
  for (final MapEntry(:key, :value) in scenario.written.entries) {
    for (final MapEntry(key: field, value: expected) in value.entries) {
      expect(after[key], containsPair(field, expected), reason: key);
    }
  }
  for (final key in after.keys) {
    if (!scenario.written.containsKey(key)) {
      expect(after[key], before[key], reason: key);
    }
  }
}

void main() {
  for (final scenario in _cases) {
    group('${scenario.type.name} ${scenario.description}', () {
      test('without a handler', () async {
        final cache = FakeCacheProvider();
        final bot = PacketHarness(cache: cache);
        await _seed(bot);
        final before = _copy(cache.store);

        await bot.send(scenario.type, scenario.payload);

        _expectStore(scenario, before, _copy(cache.store));
        expect(bot.http.calls, isEmpty);
        expect(bot.logger.errors, isEmpty);
      });

      test('with a handler', () async {
        final cache = FakeCacheProvider();
        final bot = PacketHarness(cache: cache);
        await _seed(bot);
        final before = _copy(cache.store);
        final received = <Event>[];
        for (final event in Event.values) {
          bot.on(event, (Object _) => received.add(event));
        }

        await bot.send(scenario.type, scenario.payload);

        _expectStore(scenario, before, _copy(cache.store));
        expect(
          received,
          scenario.written.isEmpty && scenario.removed.isEmpty
              ? isEmpty
              : isNotEmpty,
        );
        expect(bot.logger.errors, isEmpty);
      });

      test('without a handler and with an empty cache', () async {
        final cache = FakeCacheProvider();
        final bot = PacketHarness(cache: cache);

        await bot.send(scenario.type, scenario.payload);

        expect(cache.store.keys.toSet(), scenario.written.keys.toSet());
        expect(bot.http.calls, isEmpty);
        expect(bot.logger.errors, isEmpty);
      });

      test('without a handler and without a cache', () async {
        final bot = PacketHarness();

        await bot.send(scenario.type, scenario.payload);

        expect(bot.http.calls, isEmpty);
        expect(bot.logger.errors, isEmpty);
      });
    });
  }

  test('an emoji and a sticker deleted by an update are no longer read from '
      'the cache', () async {
    final bot = PacketHarness(
      cache: FakeCacheProvider(),
      http: FakeHttpClient(const [], (_) => 404),
    );
    await _seed(bot);
    final DataStoreContract(:emoji, :sticker) = bot.dataStore;
    expect((await emoji.get(_guild, _emoji, false))?.name, 'old');
    expect((await sticker.get(_guild, _sticker, false))?.name, 'old');

    await bot.send(PacketType.guildEmojisUpdate, {
      'guild_id': _guild,
      'emojis': [_emojiJson(_newEmoji, 'new')],
    });
    await bot.send(PacketType.guildStickersUpdate, {
      'guild_id': _guild,
      'stickers': [_stickerJson(_newSticker, 'new')],
    });

    expect((await emoji.get(_guild, _newEmoji, false))?.name, 'new');
    expect((await sticker.get(_guild, _newSticker, false))?.name, 'new');
    expect(bot.http.calls, isEmpty);
    await expectLater(
      emoji.get(_guild, _emoji, false),
      throwsA(isA<HttpStatusException>()),
    );
    await expectLater(
      sticker.get(_guild, _sticker, false),
      throwsA(isA<HttpStatusException>()),
    );
  });

  group('before', () {
    test('is the cached member, read before the cache is updated', () async {
      final cache = FakeCacheProvider();
      final bot = PacketHarness(cache: cache);
      await _seed(bot);
      GuildMemberUpdateArgs? args;
      bot.on(
        Event.guildMemberUpdate,
        (GuildMemberUpdateArgs payload) => args = payload,
      );

      await bot.send(PacketType.guildMemberUpdate, _memberJson(_user, 'new'));

      expect(args!.before!.nickname, 'old');
      expect(args!.after.nickname, 'new');
      expect(bot.http.calls, isEmpty);
    });

    test('is null when the member was not cached', () async {
      final bot = PacketHarness(cache: FakeCacheProvider());
      await _seed(bot);
      bot.http.respond = (_) => _memberJson(_user, 'new');
      GuildMemberUpdateArgs? args;
      bot.on(
        Event.guildMemberUpdate,
        (GuildMemberUpdateArgs payload) => args = payload,
      );

      await bot.send(
        PacketType.guildMemberUpdate,
        _memberJson(_newUser, 'new'),
      );

      expect(args!.before, isNull);
      expect(args!.after.nickname, 'new');
      expect(bot.http.calls, isEmpty);
    });

    test('comes before the updated member in the handlers', () async {
      final bot = PacketHarness(cache: FakeCacheProvider());
      await _seed(bot);
      final nicknames = <String?>[];
      final event = _MemberUpdate(nicknames);
      bot.on(Event.guildMemberUpdate, event.handler);

      await bot.send(PacketType.guildMemberUpdate, _memberJson(_user, 'new'));

      expect(nicknames, ['old', 'new']);
    });

    test('is the cached channel, read before the cache is updated', () async {
      final cache = FakeCacheProvider();
      final bot = PacketHarness(cache: cache);
      await _seed(bot);
      GuildChannelUpdateArgs? args;
      bot.on(
        Event.guildChannelUpdate,
        (GuildChannelUpdateArgs payload) => args = payload,
      );

      await bot.send(PacketType.channelUpdate, _channelJson(_channel, 'new'));

      expect(args!.before?.name, 'old');
      expect(args!.after.name, 'new');
    });

    test('is the cached thread, read before the cache is updated', () async {
      final cache = FakeCacheProvider();
      final bot = PacketHarness(cache: cache);
      await _seed(bot);
      GuildThreadUpdateArgs? args;
      bot.on(
        Event.guildThreadUpdate,
        (GuildThreadUpdateArgs payload) => args = payload,
      );

      await bot.send(PacketType.threadUpdate, _threadJson('new'));

      expect((args!.before as PublicThreadChannel?)?.name, 'old');
      expect((args!.after as PublicThreadChannel).name, 'new');
    });

    test('is the deleted thread when it was cached', () async {
      final cache = FakeCacheProvider();
      final bot = PacketHarness(cache: cache);
      await _seed(bot);
      GuildThreadDeleteArgs? args;
      bot.on(
        Event.guildThreadDelete,
        (GuildThreadDeleteArgs payload) => args = payload,
      );

      await bot.send(PacketType.threadDelete, {
        'id': _thread,
        'guild_id': _guild,
        'parent_id': _channel,
        'type': 11,
      });

      expect((args!.thread as PublicThreadChannel?)?.name, 'old');
    });

    test('is null for a thread that is not cached', () async {
      final cache = FakeCacheProvider();
      final bot = PacketHarness(cache: cache);
      await _seed(bot);
      cache.store.remove('channels/$_thread');
      GuildThreadUpdateArgs? args;
      bot.on(
        Event.guildThreadUpdate,
        (GuildThreadUpdateArgs payload) => args = payload,
      );

      await bot.send(PacketType.threadUpdate, _threadJson('new'));

      expect(args!.before, isNull);
      expect(args!.after.id.value, _thread);
    });
  });
}
