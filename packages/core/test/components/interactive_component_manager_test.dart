import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/components/component_failure.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

// ── Minimal context fakes ────────────────────────────────────────────────
//
// `dispatch()` only casts and forwards these; none of their members are
// read, so every getter beyond `customId` can safely be a stub.

final class _FakeInteraction implements InteractionContract {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeButtonContext implements ButtonContext {
  @override
  final String customId;
  _FakeButtonContext(this.customId);

  @override
  final InteractionContract interaction = _FakeInteraction();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeModalContext implements ModalContext {
  @override
  final String customId;
  _FakeModalContext(this.customId);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeSelectContext implements SelectContext {
  @override
  final String customId;
  _FakeSelectContext(this.customId);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

// ── Component fakes ──────────────────────────────────────────────────────
//
// `handle` is driven by an injected `FutureOr<void> Function()` so each test
// can pick the exact failure shape: returning normally, throwing
// synchronously, or returning a Future that rejects.

final class _ScriptedButton implements InteractiveButton {
  @override
  final String customId;
  final FutureOr<void> Function(ButtonContext ctx) onHandle;
  ButtonContext? received;

  _ScriptedButton(this.customId, this.onHandle);

  @override
  Button build() => throw UnimplementedError();

  @override
  FutureOr<void> handle(ButtonContext ctx) {
    received = ctx;
    return onHandle(ctx);
  }
}

final class _ScriptedModal implements InteractiveModal<String> {
  @override
  final String customId;
  final FutureOr<void> Function(ModalContext ctx, String values) onHandle;

  _ScriptedModal(this.customId, this.onHandle);

  @override
  ModalBuilder build() => throw UnimplementedError();

  @override
  FutureOr<void> handle(ModalContext ctx, String values) =>
      onHandle(ctx, values);
}

final class _ScriptedSelectMenu implements InteractiveSelectMenu<List<String>> {
  @override
  final String customId;
  final FutureOr<void> Function(SelectContext ctx, List<String> values)
  onHandle;

  _ScriptedSelectMenu(this.customId, this.onHandle);

  @override
  SelectMenu<List<String>> build() => throw UnimplementedError();

  @override
  FutureOr<void> handle(SelectContext ctx, List<String> values) =>
      onHandle(ctx, values);
}

void main() {
  group('InteractiveComponentManager.dispatch', () {
    late FakeLogger logger;
    late InteractiveComponentManager manager;

    setUp(() {
      logger = FakeLogger();
      manager = InteractiveComponentManager(logger: logger);
    });

    test('dispatch() returns a Future<void>', () {
      final button = _ScriptedButton('btn', (_) {});
      manager.register(button);

      final result = manager.dispatch('btn', [_FakeButtonContext('btn')]);

      expect(result, isA<Future<void>>());
    });

    test('unknown customId is a no-op and does not throw', () async {
      await expectLater(
        manager.dispatch('missing', [_FakeButtonContext('missing')]),
        completes,
      );
    });

    test('unknown customId is traced with its id, never warned', () async {
      await manager.dispatch('missing', [_FakeButtonContext('missing')]);

      expect(logger.traces, contains(contains('"missing"')));
      expect(logger.warnings, isEmpty);
    });

    group('with a custom id pattern', () {
      test('calls the component whose pattern matches', () async {
        final close = _ScriptedButton('ticket:close:{ticketId}', (_) {});
        final open = _ScriptedButton('ticket:open:{ticketId}', (_) {});
        manager
          ..register(close)
          ..register(open);

        await manager.dispatch('ticket:open:42', [
          _FakeButtonContext('ticket:open:42'),
        ]);

        expect(open.received?.customId, 'ticket:open:42');
        expect(close.received, isNull);
      });

      test('prefers an exact custom id, whatever the order', () async {
        final pattern = _ScriptedButton('ticket:{ticketId}', (_) {});
        final exact = _ScriptedButton('ticket:list', (_) {});
        manager
          ..register(pattern)
          ..register(exact);

        await manager.dispatch('ticket:list', [
          _FakeButtonContext('ticket:list'),
        ]);

        expect(exact.received, isNotNull);
        expect(pattern.received, isNull);
      });

      test('ignores a custom id that no pattern matches', () async {
        final button = _ScriptedButton('ticket:{ticketId}', (_) {});
        manager.register(button);

        await manager.dispatch('ticket:close:42', [
          _FakeButtonContext('ticket:close:42'),
        ]);

        expect(button.received, isNull);
      });

      test('get() takes the pattern or an id built from it', () {
        final button = _ScriptedButton('ticket:{ticketId}', (_) {});
        manager.register(button);

        expect(manager.get<InteractiveButton>('ticket:{ticketId}'), button);
        expect(manager.get<InteractiveButton>('ticket:42'), button);
        expect(
          () => manager.get<InteractiveButton>('other:42'),
          throwsA(isA<InvalidComponentException>()),
        );
      });
    });

    test(
      'invokes a successful button handler with the given context',
      () async {
        final button = _ScriptedButton('btn-ok', (_) {});
        manager.register(button);

        final ctx = _FakeButtonContext('btn-ok');
        await manager.dispatch('btn-ok', [ctx]);

        expect(button.received, same(ctx));
        expect(logger.errors, isEmpty);
      },
    );

    group('button — synchronous throw', () {
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;
        InteractiveComponent? capturedComponent;

        final button = _ScriptedButton('btn-sync', (_) {
          throw Exception('synchronous button failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedComponent = component;
            capturedError = error;
          }
          ..register(button);

        await expectLater(
          manager.dispatch('btn-sync', [_FakeButtonContext('btn-sync')]),
          completes,
        );

        expect(capturedComponent, same(button));
        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "btn-sync"')),
        );
      });
    });

    group('onComponentFailure', () {
      _ScriptedButton failing(String id) =>
          _ScriptedButton(id, (_) => throw StateError('boom'));

      test('receives the component, the error and the interaction', () async {
        final button = failing('btn-failure');
        final ctx = _FakeButtonContext('btn-failure');
        ComponentFailure? failure;
        manager
          ..onComponentFailure = (f) {
            failure = f;
          }
          ..register(button);

        await manager.dispatch('btn-failure', [ctx]);

        expect(failure?.component, same(button));
        expect(failure?.error, isA<StateError>());
        expect(failure?.interaction, same(ctx.interaction));
      });

      test('is awaited before dispatch completes', () async {
        var finished = false;
        manager
          ..onComponentFailure = (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            finished = true;
          }
          ..register(failing('btn-wait'));

        await manager.dispatch('btn-wait', [_FakeButtonContext('btn-wait')]);

        expect(finished, isTrue);
      });

      test(
        'runs after onComponentError, which a throw does not break',
        () async {
          final calls = <String>[];
          manager
            ..onComponentError = (_, _, _) {
              calls.add('error');
              throw StateError('hook');
            }
            ..onComponentFailure = (_) {
              calls.add('failure');
            }
            ..register(failing('btn-both'));

          await manager.dispatch('btn-both', [_FakeButtonContext('btn-both')]);

          expect(calls, ['error', 'failure']);
          expect(logger.errors, contains(contains('onComponentError failed')));
        },
      );

      test('a throw is logged and goes no further', () async {
        manager
          ..onComponentFailure = (_) async {
            throw StateError('refused');
          }
          ..register(failing('btn-refused'));

        await expectLater(
          manager.dispatch('btn-refused', [_FakeButtonContext('btn-refused')]),
          completes,
        );

        expect(logger.errors, contains(contains('onComponentFailure failed')));
      });

      test('is not called when the handler succeeds', () async {
        var called = false;
        manager
          ..onComponentFailure = (_) {
            called = true;
          }
          ..register(_ScriptedButton('btn-fine', (_) {}));

        await manager.dispatch('btn-fine', [_FakeButtonContext('btn-fine')]);

        expect(called, isFalse);
      });
    });

    group('button — asynchronous (Future) rejection', () {
      // This is the shape that actually kills the process today: the
      // handler is declared `async`, so it never throws synchronously to
      // its caller — it always returns a Future, which then rejects on a
      // later microtask. A test that only covers the synchronous-throw case
      // would pass even against the pre-fix `dispatch()`, because a plain
      // (non-async) `dispatch()` propagates a synchronous throw normally;
      // it is only the un-awaited *rejected Future* that becomes an
      // unhandled async error with no zone to catch it.
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;
        InteractiveComponent? capturedComponent;

        final button = _ScriptedButton('btn-async', (_) async {
          await Future<void>.delayed(Duration.zero);
          throw Exception('asynchronous button failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedComponent = component;
            capturedError = error;
          }
          ..register(button);

        await expectLater(
          manager.dispatch('btn-async', [_FakeButtonContext('btn-async')]),
          completes,
        );

        expect(capturedComponent, same(button));
        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "btn-async"')),
        );
      });

      test('never reaches the zone as an unhandled error', () async {
        Object? escapedToZone;

        final button = _ScriptedButton('btn-zone', (_) async {
          await Future<void>.delayed(Duration.zero);
          throw Exception('this must stay inside dispatch()');
        });
        manager.register(button);

        await runZonedGuarded(() async {
          await manager.dispatch('btn-zone', [_FakeButtonContext('btn-zone')]);
          // Give any stray, un-awaited microtask a chance to surface before
          // the zone guard is torn down.
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }, (error, stackTrace) => escapedToZone = error);

        expect(
          escapedToZone,
          isNull,
          reason:
              'a rejected handler Future escaped dispatch() uncaught — this '
              'is exactly the path that terminates the process outside a '
              'guarded zone',
        );
      });
    });

    group('modal — synchronous throw', () {
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;

        final modal = _ScriptedModal('modal-sync', (_, _) {
          throw Exception('synchronous modal failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedError = error;
          }
          ..register(modal);

        await expectLater(
          manager.dispatch('modal-sync', [
            _FakeModalContext('modal-sync'),
            'value',
          ]),
          completes,
        );

        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "modal-sync"')),
        );
      });
    });

    group('modal — asynchronous (Future) rejection', () {
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;

        final modal = _ScriptedModal('modal-async', (_, _) async {
          await Future<void>.delayed(Duration.zero);
          throw Exception('asynchronous modal failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedError = error;
          }
          ..register(modal);

        await expectLater(
          manager.dispatch('modal-async', [
            _FakeModalContext('modal-async'),
            'value',
          ]),
          completes,
        );

        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "modal-async"')),
        );
      });
    });

    group('select menu — synchronous throw', () {
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;

        final select = _ScriptedSelectMenu('select-sync', (_, _) {
          throw Exception('synchronous select failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedError = error;
          }
          ..register(select);

        await expectLater(
          manager.dispatch('select-sync', [
            _FakeSelectContext('select-sync'),
            <String>['a'],
          ]),
          completes,
        );

        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "select-sync"')),
        );
      });
    });

    group('select menu — asynchronous (Future) rejection', () {
      test('is caught, logged, and does not propagate', () async {
        Object? capturedError;

        final select = _ScriptedSelectMenu('select-async', (_, _) async {
          await Future<void>.delayed(Duration.zero);
          throw Exception('asynchronous select failure');
        });
        manager
          ..onComponentError = (component, error, stackTrace) {
            capturedError = error;
          }
          ..register(select);

        await expectLater(
          manager.dispatch('select-async', [
            _FakeSelectContext('select-async'),
            <String>['a'],
          ]),
          completes,
        );

        expect(capturedError, isA<Exception>());
        expect(
          logger.errors,
          contains(contains('Failed to dispatch component "select-async"')),
        );
      });
    });
  });
}
