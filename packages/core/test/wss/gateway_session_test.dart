import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/wss/encoding_strategies/json_encoder.dart';
import 'package:mineral/src/infrastructure/internals/wss/local_identify_limiter.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/sharding_config.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_orchestrator.dart';
import 'package:test/test.dart';

import '../helpers/fake_gateway.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/mocks.dart';

final _identify = OpCode.identify.value;
final _resume = OpCode.resume.value;

void main() {
  late FakeGateway gateway;
  late FakeLogger logger;
  late WebsocketOrchestrator orchestrator;
  late int fatalDisconnects;

  setUp(() async {
    gateway = await FakeGateway.start();
    logger = FakeLogger();
    fatalDisconnects = 0;
    orchestrator = WebsocketOrchestrator(
      ShardingConfig(
        token: 'token',
        intent: 0,
        version: 10,
        encoding: JsonEncoderStrategy(logger: logger),
        maxReconnectDelay: Duration.zero,
      ),
      logger: logger,
      identifyLimiter: LocalIdentifyLimiter(window: Duration.zero),
      httpClient: FakeHttpClient(
        const [],
        (_) => <String, dynamic>{'url': gateway.url, 'shards': 1},
      ),
    )..onFatalDisconnect = () async => fatalDisconnects++;
  });

  tearDown(() async {
    for (final shard in orchestrator.shards.values) {
      shard.authentication
        ..shuttingDown = true
        ..cancelHeartbeat();
      await shard.client.disconnect();
    }
    await gateway.stop();
  });

  Future<void> until(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Timed out. Frames: ${gateway.frames}, paths: ${gateway.paths}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  Future<Shard> connect() async {
    await orchestrator.createShards(FakeRunningStrategy());
    final shard = orchestrator.shards[0]!;
    await until(() => shard.authentication.sessionId != null);
    gateway.connections.first.send(
      OpCode.dispatch.value,
      type: 'TYPING_START',
      sequence: 2,
      data: <String, dynamic>{},
    );
    await until(() => shard.authentication.sequence == 2);
    return shard;
  }

  void expectResumed(GatewayFrame frame) {
    expect(frame.op, _resume);
    expect(frame.path, '/resume/');
    expect(frame.data, {'token': 'token', 'session_id': 'session-1', 'seq': 2});
  }

  void expectIdentified(GatewayFrame frame) {
    expect(frame.op, _identify);
    expect(frame.path, '/main/');
  }

  test(
    'the health of a shard follows its session and its heartbeats',
    () async {
      gateway.heartbeatInterval = const Duration(milliseconds: 50);
      final shard = await connect();
      expect(shard.authentication.health.state, ShardState.connected);
      await until(() => shard.authentication.health.latency != null);

      gateway
        ..heartbeatInterval = const Duration(minutes: 1)
        ..onResume = ((_) => true)
        ..connections.last.drop();

      await until(() => gateway.frames.length == 2);
      expectResumed(gateway.frames.last);
      expect(shard.authentication.health.state, ShardState.connecting);
      expect(shard.authentication.health.latency, isNull);

      gateway.connections.last.send(
        OpCode.dispatch.value,
        type: 'RESUMED',
        sequence: 3,
        data: <String, dynamic>{},
      );
      await until(
        () => shard.authentication.health.state == ShardState.connected,
      );

      shard.authentication.shutdown();
      expect(shard.authentication.health.state, ShardState.stopped);
    },
  );

  group('resumes the session', () {
    for (final (name, interrupt) in <(String, void Function(FakeGateway))>[
      (
        'when Discord asks to reconnect',
        (gateway) => gateway.connections.last.send(OpCode.reconnect.value),
      ),
      (
        'when the session is invalid but resumable',
        (gateway) => gateway.connections.last.send(
          OpCode.invalidSession.value,
          data: true,
        ),
      ),
      (
        'when the connection drops without a close code',
        (gateway) => gateway.connections.last.drop(),
      ),
      for (final code in [1001, 1011, 3000, 4000, 4008])
        (
          'when the connection closes with $code',
          (gateway) => unawaited(gateway.connections.last.close(code)),
        ),
    ]) {
      test(name, () async {
        await connect();

        interrupt(gateway);
        await until(() => gateway.frames.length == 2);

        expectIdentified(gateway.frames.first);
        expectResumed(gateway.frames.last);
      });
    }

    test('when a heartbeat is not acknowledged before the next one', () async {
      gateway
        ..heartbeatInterval = const Duration(milliseconds: 300)
        ..acknowledgesHeartbeats = false;
      await connect();

      await until(() => gateway.frames.length == 2);

      expectResumed(gateway.frames.last);
    });

    test('after a reconnection that failed', () async {
      gateway.onConnect = (connection) {
        if (connection.number == 2) {
          connection.drop();
          return true;
        }
        return false;
      };
      await connect();

      gateway.connections.last.drop();
      await until(() => gateway.frames.length == 2);
      await Future<void>.delayed(const Duration(milliseconds: 1500));

      expectResumed(gateway.frames.last);
      expect(gateway.frames, hasLength(2));
      expect(gateway.connections, hasLength(3));
    });

    test('on the main url when the resume url stays unreachable', () async {
      gateway.resumeUrl = 'ws://127.0.0.1:1/resume';
      await connect();

      gateway.connections.last.drop();
      await until(() => gateway.frames.length == 2);

      expect(gateway.frames.last.op, _resume);
      expect(gateway.frames.last.path, '/main/');
      expect(fatalDisconnects, 0);
    });
  });

  group('starts a new session on the main url', () {
    test('when the session is invalid', () async {
      await connect();

      gateway.connections.last.send(OpCode.invalidSession.value, data: false);
      await until(() => gateway.frames.length == 2);

      expectIdentified(gateway.frames.last);
    });

    for (final code in [1000, 4007, 4009]) {
      test('when the connection closes with $code', () async {
        await connect();

        unawaited(gateway.connections.last.close(code));
        await until(() => gateway.frames.length == 2);

        expectIdentified(gateway.frames.last);
      });
    }

    test('when Discord refuses to resume', () async {
      gateway.onResume = (connection) {
        connection.send(OpCode.invalidSession.value, data: false);
        return true;
      };
      final shard = await connect();

      gateway.connections.last.drop();
      await until(() => gateway.frames.length == 3);
      await until(() => shard.authentication.sessionId == 'session-3');

      expectResumed(gateway.frames[1]);
      expectIdentified(gateway.frames.last);
    });
  });

  test('keeps the connection when heartbeats are acknowledged', () async {
    gateway.heartbeatInterval = const Duration(milliseconds: 50);
    await connect();

    for (var i = 0; i < 5; i++) {
      gateway.connections.last.send(OpCode.heartbeat.value);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }

    expect(gateway.connections, hasLength(1));
  });
}
