import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_ban_add_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/guild_ban_remove_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_ban_add_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_ban_remove_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';
import 'helpers/packet_test_helpers.dart';

// ── IDs ───────────────────────────────────────────────────────────────────────

const _guildId = '123456789012345678';
const _userId = '111222333444555666';

// ── Payload helpers ───────────────────────────────────────────────────────────

Map<String, dynamic> _banPayload() => {
  'guild_id': _guildId,
  'user': {
    'id': _userId,
    'username': 'BannedUser',
    'discriminator': '0001',
    'avatar': null,
    'bot': false,
    'global_name': null,
    'public_flags': 0,
  },
};

ShardMessage<dynamic> _msg(String type, Map<String, dynamic> payload) =>
    ShardMessage(
      type: type,
      opCode: OpCode.dispatch,
      sequence: 1,
      payload: payload,
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late FakeCacheProvider cache;
  late FakeMarshaller marshaller;
  late Guild fakeGuild;
  late User fakeUser;
  late MockDataStore dataStore;

  setUp(() async {
    final wss = FakeWebsocketOrchestrator();
    cache = FakeCacheProvider();

    dataStore = MockDataStore();
    final ctx = buildCtx(dataStore: dataStore, wss: wss);
    fakeGuild = buildMinimalGuild(_guildId, ctx);

    marshaller = FakeMarshaller(
      cache: cache,
      entityContext: buildCtx(dataStore: dataStore, wss: wss),
    );

    fakeUser = await marshaller.serializers.user.serialize(
      await marshaller.serializers.user.normalize({
        'id': _userId,
        'username': 'BannedUser',
        'discriminator': '0001',
        'avatar': null,
        'bot': false,
        'global_name': null,
        'public_flags': 0,
      }),
    );

    when(() => dataStore.guild).thenReturn(FakeGuildPart(fakeGuild));
    when(() => dataStore.user).thenReturn(FakeUserPart(fakeUser));
  });

  // ── GUILD_BAN_ADD ──────────────────────────────────────────────────────────

  group('GuildBanAddPacket', () {
    test('packetType is PacketType.guildBanAdd', () {
      final packet = CachedEventPacket(
        GuildBanAddCacheListener(marshaller: marshaller),
        GuildBanAddPacket(dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.guildBanAdd));
      expect(packet.packetType.name, equals('GUILD_BAN_ADD'));
    });

    test('dispatches Event.guildBanAdd', () async {
      final packet = CachedEventPacket(
        GuildBanAddCacheListener(marshaller: marshaller),
        GuildBanAddPacket(dataStore: dataStore),
      );
      Event? capturedEvent;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
      }

      await packet.listen(_msg('GUILD_BAN_ADD', _banPayload()), dispatch);

      expect(capturedEvent, equals(Event.guildBanAdd));
    });

    test('payload carries guild and user', () async {
      final packet = CachedEventPacket(
        GuildBanAddCacheListener(marshaller: marshaller),
        GuildBanAddPacket(dataStore: dataStore),
      );
      GuildBanAddArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildBanAdd) {
          args = payload as GuildBanAddArgs;
        }
      }

      await packet.listen(_msg('GUILD_BAN_ADD', _banPayload()), dispatch);

      expect(args, isNotNull);
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.user.id, equals(Snowflake.parse(_userId)));
    });

    test('member cache entry is invalidated on ban add', () async {
      final memberKey = marshaller.cacheKey.member(_guildId, _userId);
      await cache.put(memberKey, {'id': _userId});

      final packet = CachedEventPacket(
        GuildBanAddCacheListener(marshaller: marshaller),
        GuildBanAddPacket(dataStore: dataStore),
      );

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {}

      await packet.listen(_msg('GUILD_BAN_ADD', _banPayload()), dispatch);

      final cached = await cache.get(memberKey);
      expect(cached, isNull);
    });
  });

  // ── GUILD_BAN_REMOVE ───────────────────────────────────────────────────────

  group('GuildBanRemovePacket', () {
    test('packetType is PacketType.guildBanRemove', () {
      final packet = CachedEventPacket(
        GuildBanRemoveCacheListener(marshaller: marshaller),
        GuildBanRemovePacket(dataStore: dataStore),
      );
      expect(packet.packetType, equals(PacketType.guildBanRemove));
      expect(packet.packetType.name, equals('GUILD_BAN_REMOVE'));
    });

    test('dispatches Event.guildBanRemove', () async {
      final packet = CachedEventPacket(
        GuildBanRemoveCacheListener(marshaller: marshaller),
        GuildBanRemovePacket(dataStore: dataStore),
      );
      Event? capturedEvent;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        capturedEvent = event;
      }

      await packet.listen(_msg('GUILD_BAN_REMOVE', _banPayload()), dispatch);

      expect(capturedEvent, equals(Event.guildBanRemove));
    });

    test('payload carries guild and user', () async {
      final packet = CachedEventPacket(
        GuildBanRemoveCacheListener(marshaller: marshaller),
        GuildBanRemovePacket(dataStore: dataStore),
      );
      GuildBanRemoveArgs? args;

      void dispatch<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        if (event == Event.guildBanRemove) {
          args = payload as GuildBanRemoveArgs;
        }
      }

      await packet.listen(_msg('GUILD_BAN_REMOVE', _banPayload()), dispatch);

      expect(args, isNotNull);
      expect(args!.guild.id, equals(Snowflake.parse(_guildId)));
      expect(args!.user.id, equals(Snowflake.parse(_userId)));
    });
  });
}
