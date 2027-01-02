import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import 'helpers/packet_harness.dart';

typedef _Json = Map<String, dynamic>;

const _guild = '100000000000000001';
const _user = '200000000000000001';
const _channel = '300000000000000001';
const _role = '500000000000000001';
const _message = '600000000000000001';

_Json _guildJson() => {
  'id': _guild,
  'name': 'crew',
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

_Json _userJson() => {
  'id': _user,
  'username': 'alice',
  'discriminator': '0',
  'avatar': 'a1b2',
  'global_name': 'Alice',
  'public_flags': 64,
};

_Json _roleJson(String name) => {
  'id': _role,
  'name': name,
  'color': 255,
  'hoist': false,
  'position': 1,
  'permissions': '1024',
  'managed': false,
  'mentionable': false,
  'flags': 0,
};

_Json _channelJson(String name) => {
  'id': _channel,
  'type': 0,
  'guild_id': _guild,
  'name': name,
  'topic': 'hello',
  'position': 2,
  'permission_overwrites': [
    {'id': _role, 'type': 0, 'allow': '1024', 'deny': '0'},
  ],
};

_Json _memberJson(String nick) => {
  'guild_id': _guild,
  'user': _userJson(),
  'nick': nick,
  'roles': [_role],
  'joined_at': '2024-01-01T00:00:00.000Z',
  'deaf': false,
  'mute': false,
  'flags': 0,
};

_Json _messageJson(String content) => {
  'id': _message,
  'type': 0,
  'channel_id': _channel,
  'guild_id': _guild,
  'author': _userJson(),
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
  'embeds': [
    {
      'title': 'title',
      'type': 'rich',
      'fields': [
        {'name': 'field', 'value': 'one', 'inline': false},
      ],
    },
  ],
};

Future<PacketHarness> _seeded() async {
  final bot = PacketHarness(cache: FakeCacheProvider());
  final serializers = bot.marshaller.serializers;
  await serializers.guild.normalize(_guildJson());
  await serializers.user.normalize(_userJson());
  await serializers.channels.normalize(_channelJson('general'));
  return bot;
}

void main() {
  test('GUILD_ROLE_UPDATE sent twice gives the same values', () async {
    final bot = await _seeded();
    final updates = <GuildRoleUpdateArgs>[];
    bot.on(.guildRoleUpdate, updates.add);
    final payload = {'guild_id': _guild, 'role': _roleJson('staff')};

    await bot.send(.guildRoleUpdate, payload);
    await bot.send(.guildRoleUpdate, payload);

    expect(updates, hasLength(2));
    final (:before, :after, guild: _) = updates.last;
    expect(before, isNotNull);
    expect(after.hasSameValues(before), isTrue);
  });

  test('GUILD_ROLE_UPDATE with another name gives other values', () async {
    final bot = await _seeded();
    final updates = <GuildRoleUpdateArgs>[];
    bot.on(.guildRoleUpdate, updates.add);

    await bot.send(.guildRoleUpdate, {
      'guild_id': _guild,
      'role': _roleJson('staff'),
    });
    await bot.send(.guildRoleUpdate, {
      'guild_id': _guild,
      'role': _roleJson('admin'),
    });

    final (:before, :after, guild: _) = updates.last;
    expect(after, before);
    expect(after.hasSameValues(before), isFalse);
  });

  test('CHANNEL_UPDATE sent twice gives the same values', () async {
    final bot = await _seeded();
    final updates = <GuildChannelUpdateArgs>[];
    bot.on(.guildChannelUpdate, updates.add);

    await bot.send(.channelUpdate, _channelJson('general'));

    final (:before, :after) = updates.last;
    expect(before, isNotNull);
    expect(after.hasSameValues(before), isTrue);
  });

  test('CHANNEL_UPDATE with another name gives other values', () async {
    final bot = await _seeded();
    final updates = <GuildChannelUpdateArgs>[];
    bot.on(.guildChannelUpdate, updates.add);

    await bot.send(.channelUpdate, _channelJson('news'));

    final (:before, :after) = updates.last;
    expect(after, before);
    expect(after.hasSameValues(before), isFalse);
  });

  test('GUILD_MEMBER_UPDATE sent twice gives the same values', () async {
    final bot = await _seeded();
    final updates = <GuildMemberUpdateArgs>[];
    bot.on(.guildMemberUpdate, updates.add);

    await bot.send(.guildMemberUpdate, _memberJson('ali'));
    await bot.send(.guildMemberUpdate, _memberJson('ali'));

    final (guild: _, :before, :after) = updates.last;
    expect(before, isNotNull);
    expect(after.hasSameValues(before), isTrue);
  });

  test('GUILD_MEMBER_UPDATE with another nick gives other values', () async {
    final bot = await _seeded();
    final updates = <GuildMemberUpdateArgs>[];
    bot.on(.guildMemberUpdate, updates.add);

    await bot.send(.guildMemberUpdate, _memberJson('ali'));
    await bot.send(.guildMemberUpdate, _memberJson('bob'));

    final (guild: _, :before, :after) = updates.last;
    expect(after, before);
    expect(after.hasSameValues(before), isFalse);
  });

  test('MESSAGE_UPDATE sent twice gives the same values', () async {
    final bot = await _seeded();
    final updates = <GuildMessageUpdateArgs>[];
    bot.on(.guildMessageUpdate, updates.add);

    await bot.send(PacketType.messageUpdate, _messageJson('hello'));
    await bot.send(PacketType.messageUpdate, _messageJson('hello'));

    final (:before, :after) = updates.last;
    expect(before, isNotNull);
    expect((after as Message).hasSameValues(before), isTrue);
  });

  test('MESSAGE_UPDATE with another content gives other values', () async {
    final bot = await _seeded();
    final updates = <GuildMessageUpdateArgs>[];
    bot.on(.guildMessageUpdate, updates.add);

    await bot.send(PacketType.messageUpdate, _messageJson('hello'));
    await bot.send(PacketType.messageUpdate, _messageJson('bye'));

    final (:before, :after) = updates.last;
    expect(after, before);
    expect((after as Message).hasSameValues(before), isFalse);
  });
}
