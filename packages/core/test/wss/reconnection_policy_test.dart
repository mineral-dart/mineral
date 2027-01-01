import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/wss/dispatchers/shard_authentication.dart';
import 'package:mineral/src/infrastructure/internals/wss/encoding_strategies/json_encoder.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/sharding_config.dart';
import 'package:mineral/src/infrastructure/io/exceptions/fatal_gateway_exception.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_client.dart';
import 'package:test/test.dart';

import '../helpers/fake_gateway.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_client.dart';
import '../helpers/mocks.dart';

final class _NoJitter implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;
}

final class _Config implements ShardingConfigContract {
  @override
  final int? maxReconnectAttempts;

  @override
  final Duration maxReconnectDelay = Duration.zero;

  _Config(this.maxReconnectAttempts);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _Wss implements WebsocketOrchestratorContract {
  @override
  final ShardingConfigContract config;

  _Wss(this.config);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Shard _shard(ShardingConfigContract config, FakeLogger logger, [String? url]) =>
    Shard(
      shardName: 'shard-0',
      shardIndex: 0,
      shardCount: 1,
      url: url ?? 'wss://fake',
      wss: _Wss(config),
      logger: logger,
      strategy: FakeRunningStrategy(),
    );

void main() {
  group('ShardingConfig', () {
    test('has no limit of reconnection attempts by default', () {
      final config = ShardingConfig(
        token: 't',
        intent: 0,
        version: 10,
        encoding: JsonEncoderStrategy(logger: FakeLogger()),
      );

      expect(config.maxReconnectAttempts, isNull);
      expect(config.maxReconnectDelay, const Duration(seconds: 60));
    });
  });

  group('ShardAuthentication.backoff', () {
    test('doubles up to the maximum delay', () {
      final random = _NoJitter();
      const max = Duration(seconds: 60);

      expect(ShardAuthentication.backoff(1, max, random).inSeconds, 2);
      expect(ShardAuthentication.backoff(5, max, random).inSeconds, 32);
      expect(ShardAuthentication.backoff(6, max, random).inSeconds, 60);
    });

    test('keeps the maximum delay after many attempts', () {
      final random = _NoJitter();

      for (final attempt in [63, 64, 100, 100000]) {
        expect(
          ShardAuthentication.backoff(
            attempt,
            const Duration(seconds: 60),
            random,
          ),
          const Duration(seconds: 60),
        );
      }
    });
  });

  group('ShardAuthentication without a limit', () {
    test('keeps reconnecting past the former limit of 10', () async {
      final logger = FakeLogger();
      final shard = _shard(_Config(null), logger)
        ..client = FakeWebsocketClient();
      final auth = ShardAuthentication(shard, random: _NoJitter());

      final errors = <Object>[];
      for (var i = 0; i < 12; i++) {
        try {
          await auth.reconnect();
        } on Object catch (error) {
          errors.add(error);
        }
      }

      expect(errors, everyElement(isA<UnimplementedError>()));
      expect(logger.errors, isNot(contains(contains('Max reconnect'))));
      expect(logger.warnings.last, contains('(attempt 12)'));
    });

    test('still stops at the limit when one is set', () async {
      final logger = FakeLogger();
      final shard = _shard(_Config(2), logger)..client = FakeWebsocketClient();
      final auth = ShardAuthentication(shard, random: _NoJitter());

      final errors = <Object>[];
      for (var i = 0; i < 3; i++) {
        try {
          await auth.reconnect();
        } on Object catch (error) {
          errors.add(error);
        }
      }

      expect(errors.last, isA<FatalGatewayException>());
    });
  });

  group('an unreachable gateway at startup', () {
    test('is retried, and the shutdown ends the retries', () async {
      final logger = FakeLogger();
      final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = closed.port;
      await closed.close();
      final config = ShardingConfig(
        token: 't',
        intent: 0,
        version: 10,
        encoding: JsonEncoderStrategy(logger: logger),
        maxReconnectDelay: Duration.zero,
      );
      final shard = _shard(config, logger, 'ws://127.0.0.1:$port');

      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        await shard.init();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        shard.authentication.shutdown();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }, (error, _) => uncaught.add(error));

      expect(logger.warnings, contains(contains('(attempt 1)')));
      expect(shard.authentication.shuttingDown, isTrue);
      expect(uncaught, isEmpty);
    });
  });

  group('WebsocketClientImpl timeouts', () {
    test('a socket that never answers is a failed attempt', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final accepted = <Socket>[];
      server.listen(accepted.add);
      addTearDown(() async {
        for (final socket in accepted) {
          socket.destroy();
        }
        await server.close();
      });
      final closes = <int?>[];
      final client = WebsocketClientImpl(
        url: 'ws://127.0.0.1:${server.port}',
        logger: FakeLogger(),
        timeout: const Duration(milliseconds: 200),
        onClose: closes.add,
      );

      await client.connect();

      expect(closes, [1006]);
    });

    test('a missing HELLO is a failed attempt, closed once', () async {
      final gateway = await FakeGateway.start();
      addTearDown(gateway.stop);
      gateway.onConnect = (_) => true;
      final closes = <int?>[];
      final client = WebsocketClientImpl(
        url: gateway.url,
        logger: FakeLogger(),
        timeout: const Duration(milliseconds: 200),
        onOpen: (_) {},
        onClose: closes.add,
      );

      await client.connect();
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(closes, [1006]);
    });

    test('a HELLO in time is not a failure', () async {
      final gateway = await FakeGateway.start();
      addTearDown(gateway.stop);
      final opened = <Object>[];
      final closes = <int?>[];
      final client = WebsocketClientImpl(
        url: gateway.url,
        logger: FakeLogger(),
        timeout: const Duration(milliseconds: 500),
        onOpen: opened.add,
        onClose: closes.add,
      );
      addTearDown(client.disconnect);

      await client.connect();

      expect(opened, hasLength(1));
      expect(closes, isEmpty);
    });
  });
}
