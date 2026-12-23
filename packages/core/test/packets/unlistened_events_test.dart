import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import 'helpers/packet_harness.dart';

const _id = '123456789012345678';

const _eventOnlyPackets = [
  PacketType.applicationCommandPermissionsUpdate,
  PacketType.autoModerationActionExecution,
  PacketType.channelInfo,
  PacketType.channelPinsUpdate,
  PacketType.entitlementCreate,
  PacketType.entitlementUpdate,
  PacketType.entitlementDelete,
  PacketType.guildAuditLogEntryCreate,
  PacketType.guildIntegrationsUpdate,
  PacketType.guildScheduledEventUserAdd,
  PacketType.guildScheduledEventUserRemove,
  PacketType.guildSoundboardSoundCreate,
  PacketType.guildSoundboardSoundUpdate,
  PacketType.guildSoundboardSoundDelete,
  PacketType.guildSoundboardSoundsUpdate,
  PacketType.integrationCreate,
  PacketType.integrationUpdate,
  PacketType.integrationDelete,
  PacketType.inviteDelete,
  PacketType.messagePollVoteAdd,
  PacketType.messagePollVoteRemove,
  PacketType.messageReactionAdd,
  PacketType.messageReactionRemove,
  PacketType.messageReactionRemoveAll,
  PacketType.messageReactionRemoveEmoji,
  PacketType.presenceUpdate,
  PacketType.soundboardSounds,
  PacketType.stageInstanceCreate,
  PacketType.stageInstanceUpdate,
  PacketType.stageInstanceDelete,
  PacketType.subscriptionCreate,
  PacketType.subscriptionUpdate,
  PacketType.subscriptionDelete,
  PacketType.threadMemberUpdate,
  PacketType.threadMembersUpdate,
  PacketType.typingStart,
  PacketType.voiceChannelEffectSend,
  PacketType.voiceChannelStartTimeUpdate,
  PacketType.voiceChannelStatusUpdate,
  PacketType.webhooksUpdate,
];

Map<String, dynamic> _identifiers() => {
  for (final key in [
    'id',
    'guild_id',
    'channel_id',
    'message_id',
    'user_id',
    'application_id',
    'guild_scheduled_event_id',
  ])
    key: _id,
  'user': {'id': _id},
  'answer_id': 1,
  'channels': <dynamic>[],
};

final class _AlwaysPacket implements ListenablePacket {
  final List<String> calls;
  _AlwaysPacket(this.calls);

  @override
  PacketType get packetType => PacketType.resumed;

  @override
  void listen(ShardMessage message, DispatchEvent dispatch) =>
      calls.add('listen');
}

final class _EventOnlyPacket extends _AlwaysPacket implements EventPacket {
  _EventOnlyPacket(super.calls);

  @override
  Set<Event> get events => const {Event.typing, Event.inviteDelete};
}

final class _RecordingCacheListener implements CacheListener<String> {
  final List<String> calls;
  _RecordingCacheListener(this.calls);

  @override
  Future<String> update(ShardMessage message) async {
    calls.add('cache');
    return 'change';
  }
}

final class _ChangePacket implements ChangePacket<String> {
  final List<String> calls;
  _ChangePacket(this.calls);

  @override
  PacketType get packetType => PacketType.resumed;

  @override
  Set<Event> get events => const {Event.typing, Event.inviteDelete};

  @override
  void listen(ShardMessage message, String change, DispatchEvent dispatch) =>
      calls.add('listen $change');
}

CachedEventPacket<String> _cachedPacket(List<String> calls) =>
    CachedEventPacket(_RecordingCacheListener(calls), _ChangePacket(calls));

void main() {
  late List<String> calls;

  setUp(() => calls = []);

  group('routing without a handler', () {
    test('a packet with other effects still runs', () async {
      final bot = PacketHarness()..packets.subscribe(_AlwaysPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, ['listen']);
    });

    test('an event-only packet does not run', () async {
      final bot = PacketHarness(cache: FakeCacheProvider())
        ..packets.subscribe(_EventOnlyPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test('a cached packet does nothing when there is no cache', () async {
      final bot = PacketHarness()..packets.subscribe(_cachedPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test('a cached packet only updates an existing cache', () async {
      final bot = PacketHarness(cache: FakeCacheProvider())
        ..packets.subscribe(_cachedPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, ['cache']);
    });
  });

  group('routing with a handler', () {
    test('one handled event is enough to run the packet', () async {
      final bot = PacketHarness()
        ..packets.subscribe(_EventOnlyPacket(calls))
        ..on(Event.inviteDelete);

      await bot.send(PacketType.resumed);

      expect(calls, ['listen']);
    });

    test('a handler of another event does not run the packet', () async {
      final bot = PacketHarness()
        ..packets.subscribe(_EventOnlyPacket(calls))
        ..on(Event.ready);

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test(
      'a cached packet updates the cache, then hands the change over',
      () async {
        final bot = PacketHarness(cache: FakeCacheProvider())
          ..packets.subscribe(_cachedPacket(calls))
          ..on(Event.typing);

        await bot.send(PacketType.resumed);

        expect(calls, ['cache', 'listen change']);
      },
    );

    test('handlers added and removed at runtime are followed', () async {
      final bot = PacketHarness()..packets.subscribe(_EventOnlyPacket(calls));

      await bot.send(PacketType.resumed);
      expect(calls, isEmpty);

      final subscription = bot.on(Event.typing);
      await bot.send(PacketType.resumed);
      expect(calls, ['listen']);

      bot.kernel.eventListener.unsubscribe(subscription);
      await bot.send(PacketType.resumed);
      expect(calls, ['listen']);
    });
  });

  group('production packets', () {
    test('PRESENCE_UPDATE reads the member once a handler exists', () async {
      final bot = PacketHarness();

      await bot.send(PacketType.presenceUpdate, _identifiers());
      expect(bot.http.calls, isEmpty);

      bot.on(Event.guildPresenceUpdate);
      await bot.send(PacketType.presenceUpdate, _identifiers());
      expect(bot.http.calls, isNotEmpty);
    });

    for (final type in _eventOnlyPackets) {
      test('${type.name} does no work without a handler', () async {
        for (final cache in [null, FakeCacheProvider()]) {
          final bot = PacketHarness(cache: cache);

          await bot.send(type, _identifiers());

          expect(bot.http.calls, isEmpty);
          expect(bot.logger.errors, isEmpty);
          expect(bot.logger.warnings, isEmpty);
        }
      });
    }
  });
}
