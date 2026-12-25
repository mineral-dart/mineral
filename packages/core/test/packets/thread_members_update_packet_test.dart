import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/io/exceptions/http_status_exception.dart';
import 'package:test/test.dart';

import '../helpers/fake_http_client.dart';
import '../helpers/raw_payloads.dart';
import 'helpers/packet_harness.dart';

const _guild = '100000000000000001';
const _thread = '400000000000000001';
const _alice = '200000000000000001';
const _bob = '200000000000000002';
const _unknown = '200000000000000009';

Map<String, dynamic> _member(String id) => {
  'user': rawUser(id),
  'nick': null,
  'roles': <String>[],
  'joined_at': '2024-01-01T00:00:00.000Z',
  'deaf': false,
  'mute': false,
  'flags': 0,
};

Object _discord(String path) {
  if (path.contains('/members/')) {
    final id = path.split('/').last;
    return id == _unknown
        ? HttpStatusException(404, 'Unknown Member')
        : _member(id);
  }
  if (path.contains('/channels/')) {
    return {
      'id': _thread,
      'type': 11,
      'guild_id': _guild,
      'parent_id': '300000000000000001',
      'owner_id': _alice,
      'name': 'thread',
      'thread_metadata': {
        'archived': false,
        'archive_timestamp': '2024-01-01T00:00:00.000Z',
        'auto_archive_duration': 1440,
        'locked': false,
      },
    };
  }
  return {
    'id': _guild,
    'name': 'guild',
    'owner_id': _alice,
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
}

Map<String, dynamic> _payload({List<String>? added, List<String>? removed}) => {
  'id': _thread,
  'guild_id': _guild,
  'member_count': 1,
  if (added != null)
    'added_members': [
      for (final id in added)
        {
          'id': _thread,
          'user_id': id,
          'join_timestamp': '2024-01-01T00:00:00.000Z',
          'flags': 0,
          'member': _member(id),
          'presence': null,
        },
    ],
  'removed_member_ids': ?removed,
};

void main() {
  late PacketHarness bot;
  late List<String> added;
  late List<String> removed;

  setUp(() {
    bot = PacketHarness(
      http: FakeHttpClient(const [], (request) => _discord(request.url.path)),
    );
    added = [];
    removed = [];
    bot
      ..on(Event.guildThreadMemberAdd, (GuildThreadMemberArgs args) {
        expect(args.thread.id.value, _thread);
        expect(args.guild.id.value, _guild);
        added.add(args.member.id.value);
      })
      ..on(Event.guildThreadMemberRemove, (GuildThreadMemberArgs args) {
        expect(args.thread.id.value, _thread);
        expect(args.guild.id.value, _guild);
        removed.add(args.member.id.value);
      });
  });

  test('emits a removal for each removed member id', () async {
    await bot.send(
      PacketType.threadMembersUpdate,
      _payload(removed: [_alice, _bob]),
    );

    expect(removed, unorderedEquals([_alice, _bob]));
    expect(added, isEmpty);
    expect(bot.logger.errors, isEmpty);
  });

  test('emits an addition when nobody was removed', () async {
    await bot.send(PacketType.threadMembersUpdate, _payload(added: [_alice]));

    expect(added, [_alice]);
    expect(removed, isEmpty);
    expect(bot.logger.errors, isEmpty);
  });

  test('emits additions and removals of the same packet', () async {
    await bot.send(
      PacketType.threadMembersUpdate,
      _payload(added: [_alice], removed: [_bob]),
    );

    expect(added, [_alice]);
    expect(removed, [_bob]);
    expect(bot.logger.errors, isEmpty);
  });

  test('skips a member Discord does not return, keeps the others', () async {
    await bot.send(
      PacketType.threadMembersUpdate,
      _payload(removed: [_unknown, _bob]),
    );

    expect(removed, [_bob]);
    expect(bot.logger.warnings.single, contains(_unknown));
    expect(bot.logger.errors, isEmpty);
  });
}
