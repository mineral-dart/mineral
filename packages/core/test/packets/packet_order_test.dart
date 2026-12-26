import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import 'helpers/packet_harness.dart';

const _guild = '100000000000000001';
const _otherGuild = '100000000000000002';
const _channel = '300000000000000001';
const _message = '600000000000000001';

/// A cache whose first read answers only after [release], like a slow network.
final class _GatedCache implements CacheProviderContract {
  final FakeCacheProvider inner = FakeCacheProvider();
  final Completer<void> _gate = Completer();
  bool _blocked = false;

  void release() => _gate.complete();

  @override
  CacheConfig config = CacheConfig.defaults();

  @override
  Future<Map<String, dynamic>?> get(String? key) async {
    if (!_blocked) {
      _blocked = true;
      await _gate.future;
    }
    return inner.get(key);
  }

  @override
  Future<void> put<T>(String key, T object, {Duration? ttl}) async =>
      inner.put(key, object, ttl: ttl);

  @override
  Future<void> remove(String key) async => inner.remove(key);

  @override
  Future<void> removeMany(List<String> keys) async => inner.removeMany(keys);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _Probe implements ListenablePacket {
  @override
  final PacketType packetType;
  final Future<void>? until;
  int calls = 0;

  _Probe(this.packetType, {this.until});

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    calls++;
    await until;
  }
}

Map<String, dynamic> _edit(String content, {String? guild}) => {
  'id': _message,
  'type': 0,
  'channel_id': _channel,
  if (guild != null) 'guild_id': guild,
  'author': {
    'id': '200000000000000001',
    'username': 'alice',
    'discriminator': '0',
    'avatar': null,
    'global_name': null,
  },
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
};

void main() {
  late _GatedCache cache;
  late PacketHarness bot;

  setUp(() {
    cache = _GatedCache();
    bot = PacketHarness(cache: cache);
  });

  /// Sends the packets in one go, then lets the first read of the cache end.
  Future<void> burst(List<(PacketType, Map<String, dynamic>)> packets) async {
    await Future.wait([
      for (final (type, payload) in packets) bot.send(type, payload),
    ]);
    cache.release();
    await pumpEventQueue();
    expect(bot.logger.errors, isEmpty);
  }

  test(
    'two edits of a guild message give the right before and after',
    () async {
      final edits = <(String?, String?)>[];
      bot.on(
        Event.guildMessageUpdate,
        (GuildMessageUpdateArgs p) =>
            edits.add((p.before?.content, p.after.content)),
      );

      await burst([
        (PacketType.messageUpdate, _edit('first', guild: _guild)),
        (PacketType.messageUpdate, _edit('second', guild: _guild)),
      ]);

      expect(edits, [(null, 'first'), ('first', 'second')]);
    },
  );

  test(
    'two edits of a direct message give the right before and after',
    () async {
      final edits = <(String?, String?)>[];
      bot.on(
        Event.privateMessageUpdate,
        (PrivateMessageUpdateArgs p) =>
            edits.add((p.before?.content, p.after.content)),
      );

      await burst([
        (PacketType.messageUpdate, _edit('first')),
        (PacketType.messageUpdate, _edit('second')),
      ]);

      expect(edits, [(null, 'first'), ('first', 'second')]);
    },
  );

  test('packets of different types keep their order too', () async {
    await burst([
      (PacketType.messageUpdate, _edit('first', guild: _guild)),
      (PacketType.messageUpdate, _edit('second', guild: _guild)),
      (PacketType.messageDelete, _edit('', guild: _guild)),
    ]);

    expect(cache.inner.store, isEmpty);
  });

  group('while a guild is held', () {
    setUp(() async {
      await bot.send(PacketType.messageUpdate, _edit('first', guild: _guild));
      expect(cache.inner.store, isEmpty);
    });

    test('another guild does not wait', () async {
      await bot.send(
        PacketType.messageUpdate,
        _edit('other', guild: _otherGuild),
      );

      expect(cache.inner.store, hasLength(1));
    });

    test('an interaction does not wait', () async {
      final probe = _Probe(PacketType.interactionCreate);
      bot.packets.subscribe(probe);

      await bot.send(PacketType.interactionCreate, {
        'type': 1,
        'guild_id': _guild,
        'data': <String, dynamic>{},
      });

      expect(probe.calls, 1);
    });

    test('a packet that only reads the cache waits', () async {
      final probe = _Probe(PacketType.webhooksUpdate);
      bot.packets.subscribe(probe);

      await bot.send(PacketType.webhooksUpdate, {'guild_id': _guild});
      expect(probe.calls, 0);

      cache.release();
      await pumpEventQueue();
      expect(probe.calls, 1);
    });
  });

  test('a packet that only reads the cache holds nothing', () async {
    final slow = Completer<void>();
    final probe = _Probe(PacketType.webhooksUpdate, until: slow.future);
    bot.packets.subscribe(probe);
    addTearDown(slow.complete);

    await bot.send(PacketType.webhooksUpdate, {'guild_id': _guild});
    await bot.send(PacketType.webhooksUpdate, {'guild_id': _guild});

    expect(probe.calls, 2);
  });

  test('without a cache, no packet waits', () async {
    final slow = Completer<void>();
    final probe = _Probe(PacketType.guildMemberChunk, until: slow.future);
    addTearDown(slow.complete);
    final uncached = PacketHarness()..packets.subscribe(probe);

    await uncached.send(PacketType.guildMemberChunk, {'guild_id': _guild});
    await uncached.send(PacketType.guildMemberChunk, {'guild_id': _guild});

    expect(probe.calls, 2);
  });
}
