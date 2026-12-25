/// Tests for THREAD_CREATE, THREAD_UPDATE, THREAD_DELETE, THREAD_LIST_SYNC and
/// THREAD_MEMBER_UPDATE.
library;

import 'dart:convert';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_create_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_delete_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_list_sync_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/thread_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_delete_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_list_sync_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_member_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/thread_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';
import 'helpers/packet_test_helpers.dart';

// ── IDs ───────────────────────────────────────────────────────────────────────

const _guildId = '123456789012345678';
const _threadId = '777888999000111222';
const _parentId = '111222333444555666';
const _otherThreadId = '777888999000111333';
const _userId = '987654321098765432';

// ── Minimal thread payload (public thread, type=11) ───────────────────────────

Map<String, dynamic> _threadPayload({
  String name = 'test-thread',
  String id = _threadId,
}) => {
  'id': id,
  'type': 11, // GUILD_PUBLIC_THREAD
  'guild_id': _guildId,
  'parent_id': _parentId,
  'name': name,
  'owner_id': '987654321098765432',
  'message_count': 0,
  'member_count': 1,
  'thread_metadata': {
    'archived': false,
    'auto_archive_duration': 60,
    'archive_timestamp': '2024-01-01T00:00:00.000Z',
    'locked': false,
    'create_timestamp': '2024-01-01T00:00:00.000Z',
  },
  'rate_limit_per_user': 0,
  'total_message_sent': 0,
  'flags': 0,
  'last_message_id': null,
  'nsfw': false,
  'permission_overwrites': <dynamic>[],
  'position': null,
};

Map<String, dynamic> _wireJson(Map<String, dynamic> payload) =>
    jsonDecode(jsonEncode(payload)) as Map<String, dynamic>;

Map<String, dynamic> _threadMemberPayload({
  String? id = _threadId,
  String? userId = _userId,
}) => {
  'id': ?id,
  'user_id': ?userId,
  'join_timestamp': '2024-01-01T00:00:00.000Z',
  'flags': 0,
  'guild_id': _guildId,
};

Member _buildMember(EntityContext ctx) {
  final memberId = Snowflake.parse(_userId);
  final guildId = Snowflake.parse(_guildId);
  return Member(
    ctx: ctx,
    id: memberId,
    username: 'testuser',
    nickname: null,
    globalName: null,
    discriminator: null,
    assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
    flags: MemberFlagsManager([], ctx: ctx),
    premiumSince: null,
    publicFlags: null,
    roles: MemberRoleManager([], guildId, memberId, ctx: ctx),
    isBot: false,
    isPending: false,
    timeout: MemberTimeout(duration: null),
    mfaEnabled: false,
    locale: null,
    premiumType: PremiumTier.none,
    joinedAt: null,
    permissions: Permissions.fromInt(0),
    accentColor: null,
    guildId: guildId,
  );
}

final class _FakeMemberPart implements MemberPartContract {
  final Member? _member;
  _FakeMemberPart(this._member);

  @override
  Future<Member?> get(Object guildId, Object id, bool force) async => _member;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

ShardMessage<dynamic> _msg(String type, Map<String, dynamic> payload) =>
    ShardMessage(
      type: type,
      opCode: OpCode.dispatch,
      sequence: 1,
      payload: payload,
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late FakeWebsocketOrchestrator wss;
  late FakeCacheProvider cache;
  late FakeMarshaller marshaller;
  late Guild fakeGuild;
  late MockDataStore dataStore;

  setUp(() {
    wss = FakeWebsocketOrchestrator();
    cache = FakeCacheProvider();

    dataStore = MockDataStore();
    fakeGuild = buildMinimalGuild(
      _guildId,
      buildCtx(dataStore: dataStore, wss: wss),
    );
    when(() => dataStore.guild).thenReturn(FakeGuildPart(fakeGuild));

    marshaller = FakeMarshaller(
      cache: cache,
      entityContext: buildCtx(dataStore: dataStore, wss: wss),
    );
  });

  // ── THREAD_CREATE ──────────────────────────────────────────────────────────

  group('ThreadCreatePacket', () {
    test('packetType is PacketType.threadCreate', () {
      final packet = CachedEventPacket(
        ThreadCreateCacheListener(marshaller: marshaller),
        ThreadCreatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.threadCreate));
      expect(packet.packetType.name, equals('THREAD_CREATE'));
    });

    test('dispatches Event.guildThreadCreate', () async {
      final packet = CachedEventPacket(
        ThreadCreateCacheListener(marshaller: marshaller),
        ThreadCreatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      Event? capturedEvent;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
      }

      await packet.listen(_msg('THREAD_CREATE', _threadPayload()), dispatch);

      expect(capturedEvent, equals(Event.guildThreadCreate));
    });

    test('payload carries guild and thread channel', () async {
      final packet = CachedEventPacket(
        ThreadCreateCacheListener(marshaller: marshaller),
        ThreadCreatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      GuildThreadCreateArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildThreadCreate) {
          args = payload as GuildThreadCreateArgs;
        }
      }

      await packet.listen(_msg('THREAD_CREATE', _threadPayload()), dispatch);

      expect(args, isNotNull);
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.channel.id, equals(Snowflake.parse(_threadId)));
      expect(args!.channel, isA<ThreadChannel>());
    });
  });

  // ── THREAD_UPDATE ──────────────────────────────────────────────────────────

  group('ThreadUpdatePacket', () {
    test('packetType is PacketType.threadUpdate', () {
      final packet = CachedEventPacket(
        ThreadUpdateCacheListener(marshaller: marshaller),
        ThreadUpdatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.threadUpdate));
      expect(packet.packetType.name, equals('THREAD_UPDATE'));
    });

    test('dispatches Event.guildThreadUpdate', () async {
      // Pre-seed thread in cache.
      final threadCacheKey = marshaller.cacheKey.channel(_threadId);
      final normalized = await marshaller.serializers.channels.normalize(
        _threadPayload(),
      );
      await cache.put(threadCacheKey, normalized);

      final packet = CachedEventPacket(
        ThreadUpdateCacheListener(marshaller: marshaller),
        ThreadUpdatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      Event? capturedEvent;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
      }

      await packet.listen(_msg('THREAD_UPDATE', _threadPayload()), dispatch);

      expect(capturedEvent, equals(Event.guildThreadUpdate));
    });

    test('before is null when no cache is configured', () async {
      // Use a marshaller WITHOUT cache.
      final noCache = FakeMarshaller(
        entityContext: buildCtx(dataStore: dataStore, wss: wss),
      );

      final packet = CachedEventPacket(
        ThreadUpdateCacheListener(marshaller: noCache),
        ThreadUpdatePacket(marshaller: noCache, dataStore: dataStore),
      );
      GuildThreadUpdateArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildThreadUpdate) {
          args = payload as GuildThreadUpdateArgs;
        }
      }

      await packet.listen(_msg('THREAD_UPDATE', _threadPayload()), dispatch);

      expect(args, isNotNull);
      expect(args!.before, isNull);
      expect(args!.after.id, equals(Snowflake.parse(_threadId)));
    });

    test('before is populated when thread is in cache', () async {
      final threadCacheKey = marshaller.cacheKey.channel(_threadId);
      final oldNormalized = await marshaller.serializers.channels.normalize(
        _threadPayload(name: 'old-thread'),
      );
      await cache.put(threadCacheKey, oldNormalized);

      final packet = CachedEventPacket(
        ThreadUpdateCacheListener(marshaller: marshaller),
        ThreadUpdatePacket(marshaller: marshaller, dataStore: dataStore),
      );
      GuildThreadUpdateArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildThreadUpdate) {
          args = payload as GuildThreadUpdateArgs;
        }
      }

      await packet.listen(
        _msg('THREAD_UPDATE', _threadPayload(name: 'new-thread')),
        dispatch,
      );

      expect(args, isNotNull);
      expect(args!.before, isNotNull);
      expect(args!.after.id, equals(Snowflake.parse(_threadId)));
    });
  });

  // ── THREAD_DELETE ──────────────────────────────────────────────────────────

  group('ThreadDeletePacket', () {
    test('packetType is PacketType.threadDelete', () {
      final packet = CachedEventPacket(
        ThreadDeleteCacheListener(marshaller: marshaller),
        ThreadDeletePacket(marshaller: marshaller, dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.threadDelete));
      expect(packet.packetType.name, equals('THREAD_DELETE'));
    });

    test('dispatches Event.guildThreadDelete', () async {
      // Pre-seed thread in cache.
      final threadCacheKey = marshaller.cacheKey.channel(_threadId);
      final normalized = await marshaller.serializers.channels.normalize(
        _threadPayload(),
      );
      await cache.put(threadCacheKey, normalized);

      final packet = CachedEventPacket(
        ThreadDeleteCacheListener(marshaller: marshaller),
        ThreadDeletePacket(marshaller: marshaller, dataStore: dataStore),
      );
      Event? capturedEvent;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
      }

      await packet.listen(_msg('THREAD_DELETE', _threadPayload()), dispatch);

      expect(capturedEvent, equals(Event.guildThreadDelete));
    });

    test('payload carries guild on delete', () async {
      // Pre-seed thread in cache so the packet can deserialize before deleting.
      final threadCacheKey = marshaller.cacheKey.channel(_threadId);
      final normalized = await marshaller.serializers.channels.normalize(
        _threadPayload(),
      );
      await cache.put(threadCacheKey, normalized);

      final packet = CachedEventPacket(
        ThreadDeleteCacheListener(marshaller: marshaller),
        ThreadDeletePacket(marshaller: marshaller, dataStore: dataStore),
      );
      GuildThreadDeleteArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildThreadDelete) {
          args = payload as GuildThreadDeleteArgs;
        }
      }

      await packet.listen(_msg('THREAD_DELETE', _threadPayload()), dispatch);

      expect(args, isNotNull);
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.thread?.id, equals(Snowflake.parse(_threadId)));
    });

    test('thread cache is invalidated on delete', () async {
      final threadCacheKey = marshaller.cacheKey.channel(_threadId);
      final normalized = await marshaller.serializers.channels.normalize(
        _threadPayload(),
      );
      await cache.put(threadCacheKey, normalized);
      expect(cache.store.containsKey(threadCacheKey), isTrue);

      final packet = CachedEventPacket(
        ThreadDeleteCacheListener(marshaller: marshaller),
        ThreadDeletePacket(marshaller: marshaller, dataStore: dataStore),
      );

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {}

      await packet.listen(_msg('THREAD_DELETE', _threadPayload()), dispatch);

      final cached = await cache.get(threadCacheKey);
      expect(cached, isNull);
    });
  });

  // ── THREAD_LIST_SYNC ───────────────────────────────────────────────────────

  group('ThreadListSyncPacket', () {
    test('packetType is PacketType.threadListSync', () {
      final packet = CachedEventPacket(
        ThreadListSyncCacheListener(marshaller: marshaller),
        ThreadListSyncPacket(marshaller: marshaller, dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.threadListSync));
      expect(packet.packetType.name, equals('THREAD_LIST_SYNC'));
    });

    test('dispatches the synced threads and the guild', () async {
      final packet = CachedEventPacket(
        ThreadListSyncCacheListener(marshaller: marshaller),
        ThreadListSyncPacket(marshaller: marshaller, dataStore: dataStore),
      );
      Event? capturedEvent;
      GuildThreadListSyncArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
        args = payload as GuildThreadListSyncArgs;
      }

      final payload = _wireJson({
        'guild_id': _guildId,
        'channel_ids': [_parentId],
        'threads': [
          _threadPayload(),
          _threadPayload(id: _otherThreadId, name: 'second'),
        ],
        'members': [_threadMemberPayload()],
      });

      await packet.listen(_msg('THREAD_LIST_SYNC', payload), dispatch);

      expect(capturedEvent, equals(Event.guildThreadListSync));
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.threads, hasLength(2));
      expect(args!.threads, everyElement(isA<ThreadChannel>()));
      expect(
        args!.threads.map((t) => t.id),
        equals([Snowflake.parse(_threadId), Snowflake.parse(_otherThreadId)]),
      );
    });

    test('dispatches an empty list when there are no threads', () async {
      final packet = CachedEventPacket(
        ThreadListSyncCacheListener(marshaller: marshaller),
        ThreadListSyncPacket(marshaller: marshaller, dataStore: dataStore),
      );
      GuildThreadListSyncArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        args = payload as GuildThreadListSyncArgs;
      }

      final payload = _wireJson({
        'guild_id': _guildId,
        'threads': <dynamic>[],
        'members': <dynamic>[],
      });

      await packet.listen(_msg('THREAD_LIST_SYNC', payload), dispatch);

      expect(args, isNotNull);
      expect(args!.threads, isEmpty);
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
    });
  });

  // ── THREAD_MEMBER_UPDATE ───────────────────────────────────────────────────

  group('ThreadMemberUpdatePacket', () {
    late FakeLogger logger;
    late ThreadChannel thread;
    late Member member;

    setUp(() async {
      logger = FakeLogger();
      final ctx = buildCtx(dataStore: dataStore, wss: wss);
      final raw = await marshaller.serializers.channels.normalize(
        _threadPayload(),
      );
      thread =
          await marshaller.serializers.channels.serialize(raw) as ThreadChannel;
      member = _buildMember(ctx);
    });

    test('packetType is PacketType.threadMemberUpdate', () {
      final packet = ThreadMemberUpdatePacket(
        logger: logger,
        dataStore: dataStore,
      );
      expect(packet.packetType, equals(PacketType.threadMemberUpdate));
      expect(packet.packetType.name, equals('THREAD_MEMBER_UPDATE'));
    });

    test('dispatches thread, guild and member', () async {
      when(() => dataStore.channel).thenReturn(FakeChannelPart(thread));
      when(() => dataStore.member).thenReturn(_FakeMemberPart(member));
      final packet = ThreadMemberUpdatePacket(
        logger: logger,
        dataStore: dataStore,
      );
      Event? capturedEvent;
      GuildThreadMemberArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
        args = payload as GuildThreadMemberArgs;
      }

      await packet.listen(
        _msg('THREAD_MEMBER_UPDATE', _wireJson(_threadMemberPayload())),
        dispatch,
      );

      expect(capturedEvent, equals(Event.guildThreadMemberUpdate));
      expect(args!.thread.id, equals(Snowflake.parse(_threadId)));
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.member.id, equals(Snowflake.parse(_userId)));
      expect(logger.warnings, isEmpty);
    });

    test('warns and dispatches nothing when the thread is unknown', () async {
      when(() => dataStore.channel).thenReturn(FakeChannelPart());
      when(() => dataStore.member).thenReturn(_FakeMemberPart(member));
      final packet = ThreadMemberUpdatePacket(
        logger: logger,
        dataStore: dataStore,
      );
      var dispatched = 0;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        dispatched++;
      }

      await packet.listen(
        _msg('THREAD_MEMBER_UPDATE', _wireJson(_threadMemberPayload())),
        dispatch,
      );

      expect(dispatched, equals(0));
      expect(logger.warnings, hasLength(1));
    });

    test('warns and dispatches nothing when the member is unknown', () async {
      when(() => dataStore.channel).thenReturn(FakeChannelPart(thread));
      when(() => dataStore.member).thenReturn(_FakeMemberPart(null));
      final packet = ThreadMemberUpdatePacket(
        logger: logger,
        dataStore: dataStore,
      );
      var dispatched = 0;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        dispatched++;
      }

      await packet.listen(
        _msg('THREAD_MEMBER_UPDATE', _wireJson(_threadMemberPayload())),
        dispatch,
      );

      expect(dispatched, equals(0));
      expect(logger.warnings, hasLength(1));
    });

    test('warns and dispatches nothing when id or user_id is absent', () async {
      when(() => dataStore.channel).thenReturn(FakeChannelPart(thread));
      when(() => dataStore.member).thenReturn(_FakeMemberPart(member));
      final packet = ThreadMemberUpdatePacket(
        logger: logger,
        dataStore: dataStore,
      );
      var dispatched = 0;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        dispatched++;
      }

      await packet.listen(
        _msg('THREAD_MEMBER_UPDATE', _wireJson(_threadMemberPayload(id: null))),
        dispatch,
      );
      await packet.listen(
        _msg(
          'THREAD_MEMBER_UPDATE',
          _wireJson(_threadMemberPayload(userId: null)),
        ),
        dispatch,
      );

      expect(dispatched, equals(0));
      expect(logger.warnings, hasLength(2));
    });
  });

  // ── PacketListener end to end ──────────────────────────────────────────────

  group('PacketListener wiring', () {
    test(
      'THREAD_LIST_SYNC reaches a listener registered on the event',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('thread_e2e');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        File('${tempDir.path}/.env').writeAsStringSync(
          'DART_ENV=development\n'
          'TOKEN=unit-test-token\n'
          'DISCORD_REST_API_VERSION=10\n'
          'DISCORD_WS_VERSION=10\n'
          'INTENT=53608447\n'
          'LOG_LEVEL=INFO\n',
        );
        final env = Env()
          ..defineOf(AppEnv.new, root: tempDir, includeDartEnv: false);
        final composition = composeApp(env: env, logger: FakeLogger());

        final listener =
            PacketListener(
                marshaller: marshaller,
                dataStore: dataStore,
                interactiveComponent: composition.appState.interactiveComponent,
                commandManager: composition.appState.commandManager,
                entityContext: buildCtx(dataStore: dataStore, wss: wss),
                runtimeState: composition.kernel.runtimeState,
              )
              ..kernel = composition.kernel
              ..init();
        addTearDown(listener.dispose);

        GuildThreadListSyncArgs? received;
        composition.kernel.eventListener.listen(
          event: Event.guildThreadListSync,
          handle: (GuildThreadListSyncArgs p) => received = p,
          customId: null,
        );

        listener.dispatcher.dispatch(
          _msg(
            'THREAD_LIST_SYNC',
            _wireJson({
              'guild_id': _guildId,
              'threads': [_threadPayload()],
              'members': <dynamic>[],
            }),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(received, isNotNull);
        expect(received!.threads, hasLength(1));
        expect(received!.guild.id, equals(Snowflake.parse(_guildId)));
      },
    );
  });
}
