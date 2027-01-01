import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/infrastructure/services/wss/send_rate_limiter.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_client.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_requested_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

Future<void> _pause(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

void main() {
  group('SendRateLimiter', () {
    late Duration now;
    late SendRateLimiter limiter;

    setUp(() {
      now = Duration.zero;
      limiter = SendRateLimiter(elapsed: () => now);
    });

    int sentNow() {
      var sent = 0;
      while (limiter.acquire() == null) {
        sent++;
      }
      return sent;
    }

    test('lets 115 sends out at once, and 5 urgent ones', () {
      expect(sentNow(), 115);

      var urgent = 0;
      while (limiter.acquire(isUrgent: true) == null) {
        urgent++;
      }
      expect(urgent, 5);
    });

    test('allows as many again once the window has gone by', () {
      sentNow();
      now = const Duration(seconds: 60);
      expect(limiter.acquire(), isNotNull);

      now = const Duration(seconds: 60, milliseconds: 2);
      expect(sentNow(), 115);
    });

    test('never lets more than 120 out in any 60 s window', () {
      final sent = <Duration>[];
      for (var tick = 0; tick < 1200; tick++) {
        now = Duration(milliseconds: tick * 500);
        if (limiter.acquire() == null) {
          sent.add(now);
        }
        if (limiter.acquire() == null) {
          sent.add(now);
        }
        if (limiter.acquire() == null) {
          sent.add(now);
        }
      }

      for (final start in sent) {
        final inWindow = sent.where(
          (at) => at >= start && at <= start + const Duration(seconds: 60),
        );
        expect(inWindow.length, lessThanOrEqualTo(120));
      }
    });

    test('tells how long to wait when the window is full', () {
      sentNow();
      now = const Duration(seconds: 10);

      final wait = limiter.acquire();

      expect(wait, greaterThanOrEqualTo(const Duration(seconds: 50)));
      expect(wait, lessThan(const Duration(seconds: 51)));
    });

    test('reset forgets the sends', () {
      sentNow();
      limiter.reset();

      expect(limiter.acquire(), isNull);
    });
  });

  group('WebsocketClientImpl send', () {
    late HttpServer server;
    late List<dynamic> received;
    late WebsocketClientImpl client;

    Future<void> connect({
      int limit = 2,
      int reserve = 0,
      Duration? window,
    }) async {
      client = WebsocketClientImpl(
        url: 'ws://127.0.0.1:${server.port}',
        logger: FakeLogger(),
        rateLimiter: SendRateLimiter(
          limit: limit,
          reserve: reserve,
          window: window ?? const Duration(milliseconds: 400),
        ),
      );
      await client.connect();
    }

    setUp(() async {
      received = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) async {
          final socket = await WebSocketTransformer.upgrade(request);
          socket.listen(received.add);
        });
    });

    tearDown(() async {
      await client.disconnect();
      await server.close(force: true);
    });

    test('holds back what is over the limit, in order', () async {
      await connect();

      for (var i = 0; i < 5; i++) {
        await client.send('$i');
      }
      await _pause(150);
      expect(received, ['0', '1']);

      await _pause(900);
      expect(received, ['0', '1', '2', '3', '4']);
    });

    test('sends a heartbeat before what is held back', () async {
      await connect(reserve: 1);

      for (var i = 0; i < 3; i++) {
        await client.send('$i');
      }
      await client.send('heartbeat', isUrgent: true);
      await _pause(100);

      expect(received, ['0', 'heartbeat']);
    });

    test('queues binary content instead of throwing', () async {
      await connect(limit: 1);
      client.interceptor.request.add(
        (message) => WebsocketRequestedMessageImpl(
          channelName: message.channelName,
          content: utf8.encode(message.content as String),
        ),
      );

      await client.send('a');
      await client.send('b');
      await _pause(900);

      expect(received, [utf8.encode('a'), utf8.encode('b')]);
    });
  });
}
