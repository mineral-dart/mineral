import 'dart:async';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_orchestrator.dart';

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

final class _Harness {
  final PacketListener packets;
  final Kernel kernel;
  final FakeHttpClient http;
  final FakeLogger logger;

  _Harness._(this.packets, this.kernel, this.http, this.logger);

  factory _Harness({CacheProviderContract? cache}) {
    final root = Directory.systemTemp.createTempSync('unlistened');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/.env').writeAsStringSync(
      'DART_ENV=development\n'
      'TOKEN=unit-test-token\n'
      'DISCORD_REST_API_VERSION=10\n'
      'DISCORD_WS_VERSION=10\n'
      'INTENT=53608447\n'
      'LOG_LEVEL=INFO\n',
    );
    final logger = FakeLogger();
    final app = composeApp(
      env: Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false),
      logger: logger,
    );
    final http = FakeHttpClient();
    final data = composeDataLayer(
      marshallerLogger: logger,
      dataStoreLogger: logger,
      httpLogger: logger,
      cache: cache,
      httpClient: http,
      wss: FakeWebsocketOrchestrator(),
      runtimeState: app.kernel.runtimeState,
    );
    final packets =
        PacketListener(
            marshaller: data.marshaller,
            dataStore: data.dataStore,
            interactiveComponent: app.appState.interactiveComponent,
            commandManager: app.appState.commandManager,
            entityContext: data.entityContext,
            runtimeState: app.kernel.runtimeState,
          )
          ..kernel = app.kernel
          ..init();
    addTearDown(packets.dispose);
    return _Harness._(packets, app.kernel, http, logger);
  }

  StreamSubscription<dynamic> on(Event event, [Function? handle]) => kernel
      .eventListener
      .listen(event: event, handle: handle ?? (Object _) {}, customId: null);

  Future<void> send(PacketType type, [Map<String, dynamic>? payload]) async {
    packets.dispatcher.dispatch(
      ShardMessage<Map<String, dynamic>>(
        type: type.name,
        opCode: OpCode.dispatch,
        sequence: 1,
        payload: payload ?? _identifiers(),
      ),
    );
    await pumpEventQueue();
  }
}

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

final class _CachedPacket extends _EventOnlyPacket
    implements CachedEventPacket {
  _CachedPacket(super.calls);

  @override
  void updateCache(ShardMessage message) => calls.add('updateCache');
}

void main() {
  late List<String> calls;

  setUp(() => calls = []);

  group('routing without a handler', () {
    test('a packet with other effects still runs', () async {
      final bot = _Harness()..packets.subscribe(_AlwaysPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, ['listen']);
    });

    test('an event-only packet does not run', () async {
      final bot = _Harness(cache: FakeCacheProvider())
        ..packets.subscribe(_EventOnlyPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test('a cached packet does nothing when there is no cache', () async {
      final bot = _Harness()..packets.subscribe(_CachedPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test('a cached packet only updates an existing cache', () async {
      final bot = _Harness(cache: FakeCacheProvider())
        ..packets.subscribe(_CachedPacket(calls));

      await bot.send(PacketType.resumed);

      expect(calls, ['updateCache']);
    });
  });

  group('routing with a handler', () {
    test('one handled event is enough to run the packet', () async {
      final bot = _Harness()
        ..packets.subscribe(_EventOnlyPacket(calls))
        ..on(Event.inviteDelete);

      await bot.send(PacketType.resumed);

      expect(calls, ['listen']);
    });

    test('a handler of another event does not run the packet', () async {
      final bot = _Harness()
        ..packets.subscribe(_EventOnlyPacket(calls))
        ..on(Event.ready);

      await bot.send(PacketType.resumed);

      expect(calls, isEmpty);
    });

    test('a cached packet runs listen and not updateCache', () async {
      final bot = _Harness(cache: FakeCacheProvider())
        ..packets.subscribe(_CachedPacket(calls))
        ..on(Event.typing);

      await bot.send(PacketType.resumed);

      expect(calls, ['listen']);
    });

    test('handlers added and removed at runtime are followed', () async {
      final bot = _Harness()..packets.subscribe(_EventOnlyPacket(calls));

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
      final bot = _Harness();

      await bot.send(PacketType.presenceUpdate);
      expect(bot.http.calls, isEmpty);

      bot.on(Event.guildPresenceUpdate);
      await bot.send(PacketType.presenceUpdate);
      expect(bot.http.calls, isNotEmpty);
    });

    for (final type in _eventOnlyPackets) {
      test('${type.name} does no work without a handler', () async {
        for (final cache in [null, FakeCacheProvider()]) {
          final bot = _Harness(cache: cache);

          await bot.send(type);

          expect(bot.http.calls, isEmpty);
          expect(bot.logger.errors, isEmpty);
          expect(bot.logger.warnings, isEmpty);
        }
      });
    }
  });
}
