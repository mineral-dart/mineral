import 'dart:convert';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_orchestrator.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

import '../helpers/fake_http_client.dart';
import '../helpers/fake_sharding_config.dart';
import '../helpers/fake_websocket_client.dart';
import '../helpers/mocks.dart';
import '../packets/helpers/packet_test_helpers.dart';

const _guildId = '613425648685547541';

final class _RecordingWss implements WebsocketOrchestratorContract {
  final List<({String guildId, List<String> fields})> requests = [];

  @override
  void requestChannelInfo(
    String guildId, {
    List<String> fields = const ['status', 'voice_start_time'],
  }) {
    requests.add((guildId: guildId, fields: fields));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Shard _shard(WebsocketOrchestrator wss, int index, FakeWebsocketClient client) {
  final shard = Shard(
    shardName: 'shard-$index',
    shardIndex: index,
    shardCount: 2,
    url: 'wss://fake',
    wss: wss,
    logger: FakeLogger(),
    strategy: FakeRunningStrategy(),
  )..client = client;
  return shard;
}

void main() {
  test('OpCode.requestChannelInfo is 43', () {
    expect(OpCode.requestChannelInfo.value, 43);
  });

  group('WebsocketOrchestrator.requestChannelInfo', () {
    late FakeLogger logger;
    late WebsocketOrchestrator wss;

    setUp(() {
      logger = FakeLogger();
      wss = WebsocketOrchestrator(
        FakeShardingConfig(),
        logger: logger,
        httpClient: FakeHttpClient(),
      );
    });

    test('sends opcode 43 on the shard of the guild only', () {
      final clients = [FakeWebsocketClient(), FakeWebsocketClient()];
      wss.shards[0] = _shard(wss, 0, clients[0]);
      wss.shards[1] = _shard(wss, 1, clients[1]);
      final index = WebsocketOrchestrator.shardIndexForGuild(_guildId, 2);

      wss.requestChannelInfo(_guildId);

      expect(clients[index].sentMessages, hasLength(1));
      expect(clients[1 - index].sentMessages, isEmpty);
      expect(
        jsonDecode(clients[index].sentMessages.single),
        equals({
          'op': 43,
          'd': {
            'guild_id': _guildId,
            'fields': ['status', 'voice_start_time'],
          },
        }),
      );
    });

    test('honours custom fields', () {
      final client = FakeWebsocketClient();
      wss.shards[0] = _shard(wss, 0, client);

      wss.requestChannelInfo(_guildId, fields: ['status']);

      final sent = jsonDecode(client.sentMessages.single) as Map;
      expect((sent['d'] as Map)['fields'], equals(['status']));
    });

    test('never sends opcode 4', () {
      final client = FakeWebsocketClient();
      wss.shards[0] = _shard(wss, 0, client);

      wss.requestChannelInfo(_guildId);

      expect(client.sentMessages.single, isNot(contains('"op":4,')));
    });

    test('with no shard for the guild, warns and does not throw', () {
      wss.shards[5] = _shard(wss, 5, FakeWebsocketClient());

      expect(() => wss.requestChannelInfo(_guildId), returnsNormally);
      expect(logger.warnings, isNotEmpty);
    });
  });

  group('Guild.requestChannelInfo', () {
    test('delegates to the orchestrator with its own id', () {
      final wss = _RecordingWss();
      final ctx = buildCtx(dataStore: MockDataStore(), wss: wss);

      buildMinimalGuild(_guildId, ctx).requestChannelInfo();

      expect(wss.requests, hasLength(1));
      expect(wss.requests.single.guildId, equals(_guildId));
      expect(
        wss.requests.single.fields,
        equals(['status', 'voice_start_time']),
      );
    });
  });
}
