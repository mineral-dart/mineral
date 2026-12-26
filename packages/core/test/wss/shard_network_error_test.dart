import 'dart:async';

import 'package:mineral/src/domains/services/wss/constants/shard_disconnect_error.dart';
import 'package:mineral/src/infrastructure/internals/wss/dispatchers/shard_network_error.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/io/exceptions/fatal_gateway_exception.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_client.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/ioc_test_helper.dart';
import '../helpers/mocks.dart';

// ── Helpers ────────────────────────────────────────────────────────────────

/// Creates a shard with configurable maxReconnectAttempts so that
/// resume/reconnect throw FatalGatewayException when set to 0.
///
/// Pass [onFatalDisconnect] to install a fatal-disconnect callback on the
/// orchestrator (used in H4 supervision tests).
Shard _createShard({
  required FakeLogger logger,
  int maxReconnect = 0,
  Future<void> Function()? onFatalDisconnect,
}) {
  final wss = FakeWebsocketOrchestrator(maxReconnectAttempts: maxReconnect)
    ..onFatalDisconnect = onFatalDisconnect;
  return Shard(
    shardName: 'test-shard-0',
    shardIndex: 0,
    shardCount: 1,
    url: 'wss://fake',
    wss: wss,
    logger: logger,
    strategy: FakeRunningStrategy(),
  );
}

/// Runs [fn] while silencing uncaught async errors (from fire-and-forget
/// futures inside dispatch). Returns any synchronous error thrown by [fn].
Object? _dispatchSilently(void Function() fn) {
  Object? caught;
  runZonedGuarded(
    () {
      try {
        fn();
      } on Object catch (e) {
        caught = e;
      }
    },
    (_, _) {
      // Silently absorb uncaught async errors from resume()/reconnect()
    },
  );
  return caught;
}

// ── Tests ──────────────────────────────────────────────────────────────────

void main() {
  group('ShardNetworkError', () {
    late FakeLogger logger;
    late void Function() restoreIoc;

    setUp(() {
      final testIoc = createTestIoc();
      logger = testIoc.logger;
      restoreIoc = testIoc.restore;
    });

    tearDown(() {
      restoreIoc();
    });

    test('does nothing when payload is null', () {
      final shard = _createShard(logger: logger)
        ..client = FakeWebsocketClient();
      ShardNetworkError(shard).dispatch(null);

      expect(logger.warnings, isEmpty);
      expect(logger.errors, isEmpty);
      expect((shard.client as FakeWebsocketClient).disconnected, isFalse);
    });

    test('does nothing when intentionalDisconnect is true', () {
      final shard = _createShard(logger: logger)
        ..client = FakeWebsocketClient();
      shard.authentication.intentionalDisconnect = true;
      ShardNetworkError(shard).dispatch(4000);

      expect(logger.warnings, isEmpty);
      expect(logger.errors, isEmpty);
      expect((shard.client as FakeWebsocketClient).disconnected, isFalse);
    });

    test('does nothing when shuttingDown is true (A5 flag split)', () {
      // shuttingDown is the separate, permanent-teardown counterpart to
      // intentionalDisconnect (see chantier A5) — it must independently
      // suppress dispatch even though intentionalDisconnect is false.
      final shard = _createShard(logger: logger)
        ..client = FakeWebsocketClient();
      shard.authentication.shuttingDown = true;
      ShardNetworkError(shard).dispatch(4000);

      expect(shard.authentication.intentionalDisconnect, isFalse);
      expect(logger.warnings, isEmpty);
      expect(logger.errors, isEmpty);
      expect((shard.client as FakeWebsocketClient).disconnected, isFalse);
    });

    group('onReconnectError', () {
      test('a non-fatal error does not throw and triggers exactly one '
          'reconnect', () async {
        final fatal = Completer<void>();
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(
          logger: logger,
          onFatalDisconnect: () async => fatal.complete(),
        )..client = fakeClient;

        final uncaughtErrors = <Object>[];
        Object? thrown;
        await runZonedGuarded(() async {
          try {
            shard.networkError.onReconnectError(
              StateError('network down'),
              StackTrace.current,
            );
          } on Object catch (e) {
            thrown = e;
            return;
          }
          expect(fakeClient.disconnectCount, equals(1));
          expect(shard.authentication.intentionalDisconnect, isTrue);
          await fatal.future.timeout(const Duration(seconds: 5));
        }, (e, _) => uncaughtErrors.add(e));

        expect(thrown, isNull);
        expect(uncaughtErrors, isEmpty);
        expect(logger.errors, contains(contains('network down')));
        expect(fakeClient.disconnectCount, equals(2));
      });

      test(
        'a fatal error runs the fatal sequence and schedules nothing',
        () async {
          var fatalCalls = 0;
          final fakeClient = FakeWebsocketClient();
          final shard = _createShard(
            logger: logger,
            maxReconnect: 5,
            onFatalDisconnect: () async => fatalCalls++,
          )..client = fakeClient;

          shard.networkError.onReconnectError(
            FatalGatewayException('nope', 4004),
            StackTrace.current,
          );
          await Future<void>.delayed(Duration.zero);

          expect(fatalCalls, equals(1));
          expect(fakeClient.disconnectCount, equals(1));
          expect(shard.authentication.intentionalDisconnect, isFalse);
          expect(logger.warnings, isNot(contains(contains('Reconnecting'))));
          expect(logger.errors, contains(contains('Fatal gateway error')));
        },
      );

      test('gives the fatal error to onFatalError before shutting down', () {
        final calls = <String>[];
        final shard = _createShard(
          logger: logger,
          onFatalDisconnect: () async => calls.add('disconnect'),
        )..client = FakeWebsocketClient();
        shard.wss.onFatalError = (error) => calls.add('error ${error.code}');

        shard.networkError.dispatch(4004);

        expect(calls, ['error 4004', 'disconnect']);
      });

      test('still shuts down when onFatalError throws', () {
        var disconnected = false;
        final shard = _createShard(
          logger: logger,
          onFatalDisconnect: () async => disconnected = true,
        )..client = FakeWebsocketClient();
        shard.wss.onFatalError = (_) => throw StateError('hook');

        shard.networkError.dispatch(4004);

        expect(disconnected, isTrue);
        expect(logger.errors, contains(contains('onFatalError failed')));
      });

      test('schedules nothing while shutting down', () async {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger, maxReconnect: 5)
          ..client = fakeClient;
        shard.authentication.shuttingDown = true;

        expect(
          () => shard.networkError.onReconnectError(
            StateError('late failure'),
            StackTrace.current,
          ),
          returnsNormally,
        );
        await Future<void>.delayed(Duration.zero);

        expect(fakeClient.disconnectCount, equals(0));
        expect(shard.authentication.intentionalDisconnect, isFalse);
        expect(logger.errors, contains(contains('late failure')));
      });

      test('errors that keep recurring stop at the fatal path once the '
          'attempt cap is reached', () async {
        final fatal = Completer<void>();
        final shard = _createShard(
          logger: logger,
          maxReconnect: 2,
          onFatalDisconnect: () async => fatal.complete(),
        )..client = FakeWebsocketClient();

        final uncaughtErrors = <Object>[];
        await runZonedGuarded(() async {
          shard.networkError.onReconnectError(
            StateError('first'),
            StackTrace.current,
          );
          await fatal.future.timeout(const Duration(seconds: 10));
        }, (e, _) => uncaughtErrors.add(e));

        expect(uncaughtErrors, isEmpty);
        expect(
          logger.errors.where((e) => e.contains('Unexpected reconnect error')),
          hasLength(greaterThan(1)),
        );
        expect(
          logger.errors,
          contains(contains('Max reconnect attempts (2) reached')),
        );
      });
    });

    group('resume codes', () {
      test('logs warning for code 4000 (unknownError)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(4000));

        expect(logger.warnings, contains(contains('code 4000')));
      });

      test('logs warning for code 4009 (sessionTimeout)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(4009));

        expect(logger.warnings, contains(contains('code 4009')));
      });

      test('disconnects client when resuming', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(4000));

        expect(fakeClient.disconnected, isTrue);
      });
    });

    group('reconnect codes', () {
      test('logs warning for code 1000 (normal)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1000));

        expect(logger.warnings, contains(contains('code 1000')));
      });

      test('logs warning for code 1001 (goingAway)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1001));

        expect(logger.warnings, contains(contains('code 1001')));
      });

      test('logs warning for code 1006 (abnormalClosure)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1006));

        expect(logger.warnings, contains(contains('code 1006')));
      });

      test('disconnects client when reconnecting', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1000));

        expect(fakeClient.disconnected, isTrue);
      });

      test('invalidates session before reconnect on code 1000', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        shard.authentication.setupRequirements({
          'session_id': 'dead-session',
          'resume_gateway_url': 'wss://old-resume',
        });
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1000));

        expect(shard.authentication.sessionId, isNull);
        expect(shard.authentication.resumeUrl, isNull);
      });
    });

    group('fatal codes', () {
      // H4 fix: dispatch() must NOT throw for fatal codes — _handleFatal
      // absorbs the error and routes to onFatalDisconnect.

      test('does NOT throw for code 4004 (H4 fix)', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;
        final networkError = ShardNetworkError(shard);

        // dispatch() must complete without throwing
        expect(() => networkError.dispatch(4004), returnsNormally);
      });

      test('logs fatal error and disconnects for code 4004', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;

        ShardNetworkError(shard).dispatch(4004);

        expect(logger.errors, contains(contains('Fatal gateway error')));
        expect(logger.errors.first, contains('4004'));
        expect(fakeClient.disconnected, isTrue);
      });

      test('logs fatal error and disconnects for code 4014', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;

        ShardNetworkError(shard).dispatch(4014);

        expect(logger.errors, contains(contains('Fatal gateway error')));
        expect(fakeClient.disconnected, isTrue);
      });

      test('logs fatal error and disconnects for code 4010 (invalidShard)', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;

        ShardNetworkError(shard).dispatch(4010);

        expect(logger.errors, contains(contains('Fatal gateway error')));
        expect(fakeClient.disconnected, isTrue);
      });
    });

    group('connect failure synthetic code (H3 fix)', () {
      // When WebsocketClientImpl.connect() catches a WebSocketException or
      // SocketException it calls _onClose(1006) — the same code that onDone
      // uses for an abnormal closure. This group asserts that code 1006
      // arriving through dispatch() triggers the reconnect path, not a no-op.

      test('code 1006 is not a no-op (does not leave warnings empty)', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1006));

        expect(
          logger.warnings,
          isNotEmpty,
          reason: 'A connect failure must not silently hang',
        );
      });

      test('code 1006 keeps the session so it can be resumed', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        shard.authentication.setupRequirements({
          'session_id': 'session',
          'resume_gateway_url': 'wss://resume',
        });
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1006));

        expect(shard.authentication.sessionId, 'session');
        expect(shard.authentication.resumeUrl, 'wss://resume');
      });

      test('code 1006 disconnects the client before reconnecting', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1006));

        expect(
          fakeClient.disconnected,
          isTrue,
          reason: 'Client must be disconnected before reconnect attempt',
        );
      });
    });

    group('unknown codes', () {
      test('logs warning about unknown code', () {
        final shard = _createShard(logger: logger)
          ..client = FakeWebsocketClient();
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(9999));

        expect(logger.warnings, contains(contains('unknown code: 9999')));
      });

      test('disconnects client for unknown code', () {
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(logger: logger)..client = fakeClient;
        final networkError = ShardNetworkError(shard);

        _dispatchSilently(() => networkError.dispatch(1234));

        expect(fakeClient.disconnected, isTrue);
      });
    });

    // ── H4 — supervised reconnection / fatal routed to hook ─────────────────

    group('H4 — reconnect/resume supervision', () {
      test('resume() throwing FatalGatewayException calls onFatalDisconnect '
          'and no uncaught error escapes', () async {
        bool fatalCalled = false;
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(
          logger: logger,
          maxReconnect: 0, // ensures resume() throws FatalGatewayException
          onFatalDisconnect: () async {
            fatalCalled = true;
          },
        )..client = fakeClient;

        final uncaughtErrors = <Object>[];
        await runZonedGuarded(() async {
          ShardNetworkError(shard).dispatch(4000); // resume code
          // Give the fire-and-forget future time to complete.
          await Future<void>.delayed(Duration.zero);
        }, (e, _) => uncaughtErrors.add(e));

        expect(
          uncaughtErrors,
          isEmpty,
          reason: 'No error must escape the zone',
        );
        expect(
          fatalCalled,
          isTrue,
          reason: 'onFatalDisconnect must be invoked',
        );
        expect(
          fakeClient.disconnected,
          isTrue,
          reason: 'Client must be disconnected on fatal',
        );
        expect(logger.errors, contains(contains('Fatal gateway error')));
      });

      test('reconnect() throwing FatalGatewayException calls onFatalDisconnect '
          'and no uncaught error escapes', () async {
        bool fatalCalled = false;
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(
          logger: logger,
          maxReconnect: 0, // ensures reconnect() throws FatalGatewayException
          onFatalDisconnect: () async {
            fatalCalled = true;
          },
        )..client = fakeClient;

        final uncaughtErrors = <Object>[];
        await runZonedGuarded(() async {
          ShardNetworkError(shard).dispatch(1000); // reconnect code
          await Future<void>.delayed(Duration.zero);
        }, (e, _) => uncaughtErrors.add(e));

        expect(
          uncaughtErrors,
          isEmpty,
          reason: 'No error must escape the zone',
        );
        expect(
          fatalCalled,
          isTrue,
          reason: 'onFatalDisconnect must be invoked',
        );
        expect(
          fakeClient.disconnected,
          isTrue,
          reason: 'Client must be disconnected on fatal',
        );
        expect(logger.errors, contains(contains('Fatal gateway error')));
      });

      test('unknown-code reconnect() throwing FatalGatewayException calls '
          'onFatalDisconnect and no uncaught error escapes', () async {
        bool fatalCalled = false;
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(
          logger: logger,
          maxReconnect: 0,
          onFatalDisconnect: () async {
            fatalCalled = true;
          },
        )..client = fakeClient;

        final uncaughtErrors = <Object>[];
        await runZonedGuarded(() async {
          ShardNetworkError(shard).dispatch(9999); // unknown code
          await Future<void>.delayed(Duration.zero);
        }, (e, _) => uncaughtErrors.add(e));

        expect(
          uncaughtErrors,
          isEmpty,
          reason: 'No error must escape the zone',
        );
        expect(
          fatalCalled,
          isTrue,
          reason: 'onFatalDisconnect must be invoked for unknown code',
        );
        expect(fakeClient.disconnected, isTrue);
      });

      test('DisconnectAction.fatal path calls onFatalDisconnect, disconnects '
          'client, cancels heartbeat, and does NOT throw', () async {
        bool fatalCalled = false;
        final fakeClient = FakeWebsocketClient();
        final shard = _createShard(
          logger: logger,
          onFatalDisconnect: () async {
            fatalCalled = true;
          },
        )..client = fakeClient;

        final uncaughtErrors = <Object>[];
        await runZonedGuarded(() async {
          // dispatch() must complete without throwing
          expect(
            () => ShardNetworkError(shard).dispatch(4004),
            returnsNormally,
          );
          await Future<void>.delayed(Duration.zero);
        }, (e, _) => uncaughtErrors.add(e));

        expect(
          uncaughtErrors,
          isEmpty,
          reason: 'Fatal path must not throw from a callback',
        );
        expect(
          fatalCalled,
          isTrue,
          reason: 'onFatalDisconnect must be called on fatal code',
        );
        expect(
          fakeClient.disconnected,
          isTrue,
          reason: 'Client must be disconnected',
        );
        expect(logger.errors, contains(contains('Fatal gateway error')));
      });

      test('DisconnectAction.fatal path invokes onFatalDisconnect '
          'even when it is null (no-op)', () {
        final fakeClient = FakeWebsocketClient();
        // onFatalDisconnect intentionally left null
        final shard = _createShard(logger: logger)..client = fakeClient;

        expect(() => ShardNetworkError(shard).dispatch(4004), returnsNormally);
        expect(fakeClient.disconnected, isTrue);
        expect(logger.errors, contains(contains('Fatal gateway error')));
      });
    });
  });

  group('ShardDisconnectError enum', () {
    test('fatal codes include all expected Discord fatal codes', () {
      final fatalCodes = ShardDisconnectError.values
          .where((e) => e.action == DisconnectAction.fatal)
          .map((e) => e.code)
          .toList();

      expect(fatalCodes, containsAll([4004, 4010, 4011, 4012, 4013, 4014]));
    });

    test('every enum value has a non-empty message', () {
      for (final error in ShardDisconnectError.values) {
        expect(
          error.message,
          isNotEmpty,
          reason: '${error.name} should have a non-empty message',
        );
      }
    });

    test('every enum value has a valid action', () {
      for (final error in ShardDisconnectError.values) {
        expect(
          error.action,
          isIn([
            DisconnectAction.resume,
            DisconnectAction.reconnect,
            DisconnectAction.fatal,
          ]),
        );
      }
    });
  });
}
