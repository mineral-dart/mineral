import 'dart:async';
import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/services/wss/websocket_orchestrator.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_orchestrator.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

import '../helpers/fake_response.dart';
import '../helpers/fake_sharding_config.dart';
import '../helpers/fake_websocket_client.dart';
import '../helpers/mocks.dart';

// ── Helpers ────────────────────────────────────────────────────────────────

RequestQueueEntry _entry(String uid) =>
    (uid: uid, targetKeys: ['data'], completer: Completer<dynamic>());

final class _NoopHttpClient implements HttpClientContract {
  @override
  HttpClientConfig get config => throw UnimplementedError();
  @override
  HttpClientStatus get status => throw UnimplementedError();
  @override
  HttpInterceptor get interceptor => throw UnimplementedError();
  @override
  Future<Response<T>> get<T>(RequestContract r) => throw UnimplementedError();
  @override
  Future<Response<T>> post<T>(RequestContract r) => throw UnimplementedError();
  @override
  Future<Response<T>> put<T>(RequestContract r) => throw UnimplementedError();
  @override
  Future<Response<T>> patch<T>(RequestContract r) => throw UnimplementedError();
  @override
  Future<Response<T>> delete<T>(RequestContract r) =>
      throw UnimplementedError();
  @override
  Future<Response<T>> send<T>(RequestContract r) => throw UnimplementedError();
}

final class _StatusHttpClient extends _NoopHttpClient {
  final int statusCode;

  _StatusHttpClient(this.statusCode);

  @override
  HttpClientStatus get status => HttpClientStatusImpl();

  @override
  Future<Response<T>> get<T>(RequestContract r) async =>
      FakeResponse<dynamic>(statusCode, <String, dynamic>{}, bodyString: 'body')
          as Response<T>;
}

// ── Tests ──────────────────────────────────────────────────────────────────

void main() {
  group('WebsocketOrchestrator.getWebsocketEndpoint', () {
    WebsocketOrchestrator build(int status) => WebsocketOrchestrator(
      FakeShardingConfig(),
      logger: FakeLogger(),
      httpClient: _StatusHttpClient(status),
    );

    test('200 returns the body', () async {
      expect(await build(200).getWebsocketEndpoint(), isEmpty);
    });

    test('401 throws TokenException', () {
      expect(build(401).getWebsocketEndpoint(), throwsA(isA<TokenException>()));
    });

    for (final code in [403, 404, 429, 500]) {
      test('$code throws HttpStatusException carrying status and body', () {
        expect(
          build(code).getWebsocketEndpoint(),
          throwsA(
            isA<HttpStatusException>()
                .having((e) => e.statusCode, 'statusCode', code)
                .having((e) => e.body, 'body', 'body'),
          ),
        );
      });
    }
  });

  group('WebsocketOrchestrator — request queue', () {
    late WebsocketOrchestrator orchestrator;

    setUp(() {
      orchestrator = WebsocketOrchestrator(
        FakeShardingConfig(),
        logger: FakeLogger(),
        httpClient: _NoopHttpClient(),
      );
    });

    group('addToRequestQueue', () {
      test('adds an entry to the queue', () {
        final entry = _entry('uid-1');
        orchestrator.addToRequestQueue(entry);

        expect(orchestrator.requestQueue, hasLength(1));
        expect(orchestrator.requestQueue.first.uid, equals('uid-1'));
      });

      test('preserves insertion order', () {
        orchestrator
          ..addToRequestQueue(_entry('a'))
          ..addToRequestQueue(_entry('b'))
          ..addToRequestQueue(_entry('c'));

        final uids = orchestrator.requestQueue.map((e) => e.uid).toList();
        expect(uids, equals(['a', 'b', 'c']));
      });
    });

    group('findInRequestQueue', () {
      test('returns the entry when uid matches', () {
        final entry = _entry('target');
        orchestrator.addToRequestQueue(entry);

        final found = orchestrator.findInRequestQueue('target');

        expect(found, isNotNull);
        expect(found!.uid, equals('target'));
      });

      test('returns null when uid is not present', () {
        orchestrator.addToRequestQueue(_entry('other'));

        expect(orchestrator.findInRequestQueue('missing'), isNull);
      });

      test('returns null on empty queue', () {
        expect(orchestrator.findInRequestQueue('anything'), isNull);
      });

      test('returns first match when multiple entries exist', () {
        orchestrator
          ..addToRequestQueue(_entry('a'))
          ..addToRequestQueue(_entry('b'));

        final found = orchestrator.findInRequestQueue('b');
        expect(found?.uid, equals('b'));
      });
    });

    group('removeFromRequestQueue', () {
      test('removes the specified entry', () {
        final entry = _entry('to-remove');
        orchestrator
          ..addToRequestQueue(entry)
          ..removeFromRequestQueue(entry);

        expect(orchestrator.requestQueue, isEmpty);
      });

      test('only removes the specified entry', () {
        final keep = _entry('keep');
        final remove = _entry('remove');
        orchestrator
          ..addToRequestQueue(keep)
          ..addToRequestQueue(remove)
          ..removeFromRequestQueue(remove);

        expect(orchestrator.requestQueue, hasLength(1));
        expect(orchestrator.requestQueue.first.uid, equals('keep'));
      });

      test('is a no-op when entry is not in the queue', () {
        final outside = _entry('outside');
        orchestrator.addToRequestQueue(_entry('inside'));

        expect(
          () => orchestrator.removeFromRequestQueue(outside),
          returnsNormally,
        );
        expect(orchestrator.requestQueue, hasLength(1));
      });
    });

    group('requestQueue immutability', () {
      test('exposed list is unmodifiable', () {
        orchestrator.addToRequestQueue(_entry('a'));

        expect(
          () => orchestrator.requestQueue.add(_entry('b')),
          throwsUnsupportedError,
        );
      });
    });
  });

  group('WebsocketOrchestrator.shardIndexForGuild', () {
    test('maps a known guild id onto its shard with 2 shards', () {
      expect(
        WebsocketOrchestrator.shardIndexForGuild('175928847299117063', 2),
        equals(0),
      );
      expect(WebsocketOrchestrator.shardIndexForGuild('4194304', 2), equals(1));
      expect(WebsocketOrchestrator.shardIndexForGuild('8388608', 2), equals(0));
    });

    test('returns 0 when there are no shards', () {
      expect(WebsocketOrchestrator.shardIndexForGuild('4194304', 0), equals(0));
    });
  });

  group('WebsocketOrchestrator.setBotPresence', () {
    late FakeWebsocketClient client;
    late WebsocketOrchestrator wss;

    setUp(() {
      client = FakeWebsocketClient();
      wss = WebsocketOrchestrator(
        FakeShardingConfig(),
        logger: FakeLogger(),
        httpClient: _NoopHttpClient(),
      );
      wss.shards[0] = Shard(
        shardName: 'shard-0',
        shardIndex: 0,
        shardCount: 1,
        url: 'wss://fake',
        wss: wss,
        logger: FakeLogger(),
        strategy: FakeRunningStrategy(),
      )..client = client;
    });

    Map<String, dynamic> sent() =>
        (jsonDecode(client.sentMessages.single) as Map<String, dynamic>)['d']
            as Map<String, dynamic>;

    test('sends the wire value of the status', () {
      wss.setBotPresence(null, StatusType.doNotDerange, null);

      expect(sent()['status'], equals('dnd'));
    });

    test('defaults to online without a status', () {
      wss.setBotPresence(null, null, null);

      expect(sent()['status'], equals('online'));
    });

    test('encodes the activities and the since', () {
      wss.setBotPresence([BotActivity.playing('x')], StatusType.idle, true);

      expect(sent()['status'], equals('idle'));
      expect(sent()['since'], isA<int>());
      expect(
        sent()['activities'],
        equals([
          {'name': 'x', 'type': 0},
        ]),
      );
    });
  });

  group('WebsocketOrchestrator.getMemberPresence', () {
    test('sends a nonce of at most 32 bytes that keys the request', () {
      final client = FakeWebsocketClient();
      final wss = WebsocketOrchestrator(
        FakeShardingConfig(),
        logger: FakeLogger(),
        httpClient: _NoopHttpClient(),
      );
      wss.shards[0] = Shard(
        shardName: 'shard-0',
        shardIndex: 0,
        shardCount: 1,
        url: 'wss://fake',
        wss: wss,
        logger: FakeLogger(),
        strategy: FakeRunningStrategy(),
      )..client = client;

      unawaited(wss.getMemberPresence('613425648685547541', '1'));

      final sent = jsonDecode(client.sentMessages.single) as Map;
      final nonce = (sent['d'] as Map)['nonce'] as String;
      expect(utf8.encode(nonce).length, lessThanOrEqualTo(32));
      expect(wss.findInRequestQueue(nonce), isNotNull);
    });
  });
}
