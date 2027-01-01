import 'dart:async';

import 'package:mineral/src/domains/scheduler/scheduled_task.dart';
import 'package:mineral/src/domains/scheduler/scheduler.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/domains/storage/storage_contract.dart';
import 'package:mineral/src/infrastructure/services/storage/memory_storage.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

final class _SlowReads implements StorageContract {
  final StorageContract _storage;
  Future<void> gate = Future.value();

  _SlowReads(this._storage);

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    await gate;
    return _storage.read(key);
  }

  @override
  Future<void> init() => _storage.init();

  @override
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix) =>
      _storage.readAll(prefix);

  @override
  Future<void> write(String key, Map<String, dynamic> value) =>
      _storage.write(key, value);

  @override
  Future<void> delete(String key) => _storage.delete(key);

  @override
  Future<void> deleteAll(String prefix) => _storage.deleteAll(prefix);

  @override
  Future<void> dispose() => _storage.dispose();
}

final class _FakeTimer implements Timer {
  final Duration delay;
  final void Function() run;
  bool active = true;

  _FakeTimer(this.delay, this.run);

  @override
  void cancel() => active = false;

  @override
  bool get isActive => active;

  @override
  int get tick => 0;

  void fire() {
    active = false;
    run();
  }
}

void main() {
  late MemoryStorage storage;
  late FakeLogger logger;
  late DateTime clock;
  late List<_FakeTimer> timers;
  late Scheduler scheduler;

  Scheduler build({
    Duration grace = const Duration(milliseconds: 20),
    ShardPlan? plan,
    StorageContract? from,
  }) {
    return Scheduler(
      storage: from ?? storage,
      logger: logger,
      now: () => clock,
      createTimer: (delay, run) {
        final timer = _FakeTimer(delay, run);
        timers.add(timer);
        return timer;
      },
      shutdownGrace: grace,
      shardPlan: plan,
    );
  }

  _FakeTimer activeTimer() => timers.lastWhere((timer) => timer.active);

  Future<void> advance(Duration by) async {
    clock = clock.add(by);
    activeTimer().fire();
    await pumpEventQueue();
  }

  setUp(() {
    storage = MemoryStorage();
    logger = FakeLogger();
    clock = DateTime.utc(2026, 1, 1, 12);
    timers = [];
    scheduler = build();
  });

  group('handle', () {
    test('rejects a name registered twice', () {
      scheduler.handle('a', (_) {});

      expect(() => scheduler.handle('a', (_) {}), throwsArgumentError);
    });
  });

  group('at / after', () {
    test('rejects a name without handler', () async {
      await expectLater(scheduler.at(clock, 'missing'), throwsArgumentError);
    });

    test('persists the task before completing', () async {
      scheduler.handle('a', (_) {});

      final task = await scheduler.after(
        const Duration(minutes: 5),
        'a',
        data: {'k': 'v'},
        id: 'one',
      );

      expect(task.runAt, clock.add(const Duration(minutes: 5)));
      final stored = await storage.read('scheduler/one');
      expect(ScheduledTask.fromJson(stored!).data, {'k': 'v'});
    });

    test('a given id replaces the previous task', () async {
      scheduler.handle('a', (_) {});

      await scheduler.after(const Duration(minutes: 1), 'a', id: 'one');
      await scheduler.after(const Duration(minutes: 9), 'a', id: 'one');

      final pending = await scheduler.pending();
      expect(pending, hasLength(1));
      expect(pending.single.runAt, clock.add(const Duration(minutes: 9)));
    });

    test('pending is sorted and filtered by name', () async {
      scheduler
        ..handle('a', (_) {})
        ..handle('b', (_) {});

      await scheduler.after(const Duration(minutes: 9), 'a', id: 'late');
      await scheduler.after(const Duration(minutes: 1), 'b', id: 'early');
      await scheduler.after(const Duration(minutes: 5), 'a', id: 'mid');

      expect((await scheduler.pending()).map((t) => t.id), [
        'early',
        'mid',
        'late',
      ]);
      expect((await scheduler.pending(name: 'a')).map((t) => t.id), [
        'mid',
        'late',
      ]);
    });

    test('cancel removes the task and says whether it existed', () async {
      scheduler.handle('a', (_) {});
      await scheduler.after(const Duration(minutes: 1), 'a', id: 'one');

      expect(await scheduler.cancel('one'), isTrue);
      expect(await scheduler.cancel('one'), isFalse);
      expect(await storage.read('scheduler/one'), isNull);
    });
  });

  group('start', () {
    test('runs overdue persisted tasks then deletes them', () async {
      final ran = <ScheduledTask>[];
      await storage.write(
        'scheduler/old',
        ScheduledTask(
          id: 'old',
          name: 'a',
          runAt: clock.subtract(const Duration(days: 2)),
          data: {'k': 1},
        ).toJson(),
      );
      scheduler.handle('a', ran.add);

      await scheduler.start();
      await pumpEventQueue();

      expect(ran.single.data, {'k': 1});
      expect(await storage.read('scheduler/old'), isNull);
    });

    test('is idempotent', () async {
      var runs = 0;
      scheduler.handle('a', (_) => runs++);
      await scheduler.at(clock, 'a', id: 'one');

      await Future.wait([scheduler.start(), scheduler.start()]);
      await scheduler.start();
      await pumpEventQueue();

      expect(runs, 1);
    });

    test('keeps a task without handler and warns once', () async {
      await storage.write(
        'scheduler/orphan',
        ScheduledTask(id: 'orphan', name: 'ghost', runAt: clock).toJson(),
      );

      await scheduler.start();
      await scheduler.start();
      await pumpEventQueue();

      expect(await storage.read('scheduler/orphan'), isNotNull);
      expect(logger.warnings, hasLength(1));
      expect(logger.warnings.single, contains('ghost'));
    });

    test('runs a kept task once its handler is registered', () async {
      final ran = <String>[];
      await storage.write(
        'scheduler/orphan',
        ScheduledTask(id: 'orphan', name: 'ghost', runAt: clock).toJson(),
      );
      await scheduler.start();

      scheduler.handle('ghost', (task) => ran.add(task.id));
      activeTimer().fire();
      await pumpEventQueue();

      expect(ran, ['orphan']);
    });

    test('arms one timer for the nearest task', () async {
      scheduler.handle('a', (_) {});
      await scheduler.after(const Duration(minutes: 30), 'a');
      await scheduler.after(const Duration(minutes: 10), 'a');
      await scheduler.start();

      expect(activeTimer().delay, const Duration(minutes: 10));
      expect(timers.where((timer) => timer.active), hasLength(1));
    });

    test('clamps the timer to 24 hours and catches up', () async {
      final ran = <String>[];
      scheduler.handle('a', (task) => ran.add(task.id));
      await scheduler.after(const Duration(days: 60), 'a', id: 'far');
      await scheduler.start();

      expect(activeTimer().delay, const Duration(hours: 24));

      await advance(const Duration(hours: 24));
      expect(ran, isEmpty);
      expect(activeTimer().delay, const Duration(hours: 24));

      clock = clock.add(const Duration(days: 60));
      activeTimer().fire();
      await pumpEventQueue();
      expect(ran, ['far']);
    });

    test('a task scheduled after start runs on its timer', () async {
      final ran = <String>[];
      scheduler.handle('a', (task) => ran.add(task.id));
      await scheduler.start();

      await scheduler.after(const Duration(minutes: 3), 'a', id: 'one');
      expect(activeTimer().delay, const Duration(minutes: 3));

      await advance(const Duration(minutes: 3));
      expect(ran, ['one']);
      expect(await storage.read('scheduler/one'), isNull);
    });

    test('a date in the past runs as soon as possible', () async {
      final ran = <String>[];
      scheduler.handle('a', (task) => ran.add(task.id));
      await scheduler.start();

      await scheduler.at(
        clock.subtract(const Duration(hours: 1)),
        'a',
        id: 'late',
      );
      expect(activeTimer().delay, Duration.zero);

      activeTimer().fire();
      await pumpEventQueue();
      expect(ran, ['late']);
    });

    test('a slow task does not delay the others', () async {
      final gate = Completer<void>();
      final ran = <String>[];
      scheduler
        ..handle('slow', (_) => gate.future)
        ..handle('fast', (task) => ran.add(task.id));
      await scheduler.at(clock, 'slow', id: 's');
      await scheduler.at(clock, 'fast', id: 'f');

      await scheduler.start();
      await pumpEventQueue();

      expect(ran, ['f']);
      expect(await storage.read('scheduler/s'), isNotNull);

      gate.complete();
      await pumpEventQueue();
      expect(await storage.read('scheduler/s'), isNull);
    });
  });

  group('failures', () {
    test('retries after 1, 5, 15, 60 minutes then drops the task', () async {
      final errors = <int>[];
      scheduler
        ..handle('a', (_) => throw StateError('boom'))
        ..onTaskError = (task, error, stackTrace) => errors.add(task.attempts);
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();
      await pumpEventQueue();

      for (final minutes in [1, 5, 15, 60]) {
        expect(activeTimer().delay, Duration(minutes: minutes));
        final stored = ScheduledTask.fromJson(
          (await storage.read('scheduler/one'))!,
        );
        expect(stored.runAt, clock.add(Duration(minutes: minutes)));
        await advance(Duration(minutes: minutes));
      }

      expect(errors, [0, 1, 2, 3, 4]);
      expect(await storage.read('scheduler/one'), isNull);
      expect(logger.errors.single, contains('one'));
    });

    test('persists the attempts', () async {
      scheduler.handle('a', (_) => throw StateError('boom'));
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();
      await pumpEventQueue();

      final stored = ScheduledTask.fromJson(
        (await storage.read('scheduler/one'))!,
      );
      expect(stored.attempts, 1);
    });

    test('an error thrown by onTaskError is logged', () async {
      scheduler
        ..handle('a', (_) => throw StateError('boom'))
        ..onTaskError = (_, _, _) => throw StateError('hook');
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();
      await pumpEventQueue();

      expect(logger.errors.single, contains('hook'));
      expect(await storage.read('scheduler/one'), isNotNull);
    });

    test('a task cancelled while running is not resurrected', () async {
      final gate = Completer<void>();
      scheduler.handle('a', (_) async {
        await gate.future;
        throw StateError('boom');
      });
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();
      await pumpEventQueue();

      await scheduler.cancel('one');
      gate.complete();
      await pumpEventQueue();

      expect(await storage.read('scheduler/one'), isNull);
      expect(await scheduler.pending(), isEmpty);
    });

    test('a task replaced while running keeps its replacement', () async {
      final gate = Completer<void>();
      final ran = <String>[];
      scheduler.handle('a', (task) async {
        ran.add(task.data['v'] as String);
        if (task.data['v'] == 'first') {
          await gate.future;
        }
      });
      await scheduler.at(clock, 'a', id: 'one', data: {'v': 'first'});
      await scheduler.start();
      await pumpEventQueue();

      await scheduler.at(
        clock.add(const Duration(hours: 1)),
        'a',
        id: 'one',
        data: {'v': 'second'},
      );
      gate.complete();
      await pumpEventQueue();

      final stored = await storage.read('scheduler/one');
      expect(stored!['data'], {'v': 'second'});
      expect(ran, ['first']);
    });
  });

  group('every', () {
    test('rejects a non positive interval', () {
      expect(
        () => scheduler.every(Duration.zero, () {}, name: 'x'),
        throwsArgumentError,
      );
    });

    test('first run after one interval, armed by start', () async {
      var runs = 0;
      scheduler.every(const Duration(minutes: 10), () => runs++, name: 'x');
      expect(timers, isEmpty);

      await scheduler.start();
      expect(activeTimer().delay, const Duration(minutes: 10));
      expect(runs, 0);

      await advance(const Duration(minutes: 10));
      await advance(const Duration(minutes: 10));
      expect(runs, 2);
    });

    test('armed immediately after start', () async {
      await scheduler.start();
      scheduler.every(const Duration(minutes: 1), () {}, name: 'x');

      expect(activeTimer().delay, const Duration(minutes: 1));
    });

    test('never overlaps itself', () async {
      final gate = Completer<void>();
      var runs = 0;
      scheduler.every(const Duration(minutes: 1), () {
        runs++;
        return gate.future;
      }, name: 'x');
      await scheduler.start();

      await advance(const Duration(minutes: 1));
      await advance(const Duration(minutes: 1));
      expect(runs, 1);

      gate.complete();
      await pumpEventQueue();
      await advance(const Duration(minutes: 1));
      expect(runs, 2);
    });

    test('a throwing callback is logged and ticks go on', () async {
      var runs = 0;
      scheduler.every(const Duration(minutes: 1), () {
        runs++;
        throw StateError('boom');
      }, name: 'x');
      await scheduler.start();

      await advance(const Duration(minutes: 1));
      await advance(const Duration(minutes: 1));

      expect(runs, 2);
      expect(logger.errors, hasLength(2));
      expect(logger.errors.first, contains('x'));
    });
  });

  group('daily', () {
    setUp(() => clock = DateTime(2026, 1, 1, 10));

    test('waits for the next occurrence then every day', () async {
      var runs = 0;
      scheduler.daily(hour: 12, minute: 30, run: () => runs++, name: 'd');
      await scheduler.start();

      expect(activeTimer().delay, const Duration(hours: 2, minutes: 30));

      clock = DateTime(2026, 1, 1, 12, 30);
      activeTimer().fire();
      await pumpEventQueue();

      expect(runs, 1);
      expect(activeTimer().delay, const Duration(hours: 24));
    });

    test('goes to tomorrow when the time has passed', () async {
      scheduler.daily(hour: 8, run: () {}, name: 'd');
      await scheduler.start();

      expect(activeTimer().delay, const Duration(hours: 22));
    });

    test('rejects an invalid time', () {
      expect(
        () => scheduler.daily(hour: 24, run: () {}, name: 'd'),
        throwsRangeError,
      );
      expect(
        () => scheduler.daily(hour: 1, minute: 60, run: () {}, name: 'd'),
        throwsRangeError,
      );
    });
  });

  group('shards in several processes', () {
    late List<String> ran;

    Scheduler process(List<int> ids, {int total = 4}) {
      final scheduler = build(
        plan: ShardPlan(total: total, ids: ids),
      );
      return scheduler
        ..handle('a', (task) => ran.add('${ids.first}:${task.id}'));
    }

    setUp(() => ran = []);

    test('a task runs in the process that created it', () async {
      await process([0, 1]).at(clock, 'a', id: 'first');
      await process([2, 3]).at(clock, 'a', id: 'second');

      await process([0, 1]).start();
      await pumpEventQueue();
      expect(ran, ['0:first']);

      await process([2, 3]).start();
      await pumpEventQueue();
      expect(ran, ['0:first', '2:second']);
      expect(await storage.readAll('scheduler/'), isEmpty);
    });

    test('a task saved without a shard runs with shard 0', () async {
      scheduler.handle('a', (_) {});
      await scheduler.at(clock, 'a', id: 'old');

      await process([1]).start();
      await process([0]).start();
      await pumpEventQueue();

      expect(ran, ['0:old']);
    });

    test('a task is kept when its shard no longer exists', () async {
      await process([3]).at(clock, 'a', id: 'one');

      await process([0], total: 2).start();
      await process([1], total: 2).start();
      await pumpEventQueue();

      expect(ran, ['1:one']);
    });

    test('a process sees, cancels and replaces the tasks of another', () async {
      final owner = process([0]);
      final other = process([1]);
      await owner.start();
      final ownerTimers = [...timers];
      await other.start();
      final later = clock.add(const Duration(minutes: 1));
      await owner.at(later, 'a', id: 'cancelled');
      await owner.at(later, 'a', id: 'replaced');
      ownerTimers.addAll(timers);
      final ownerTimer = ownerTimers.lastWhere((timer) => timer.active);

      expect(await other.pending(), hasLength(2));
      expect(await other.cancel('cancelled'), isTrue);
      expect(await other.cancel('missing'), isFalse);
      await other.at(later, 'a', id: 'replaced');
      final otherTimer = timers.lastWhere((timer) => timer.active);

      clock = later;
      ownerTimer.fire();
      await pumpEventQueue();
      expect(ran, isEmpty);

      otherTimer.fire();
      await pumpEventQueue();
      expect(ran, ['1:replaced']);
      expect(await storage.readAll('scheduler/'), isEmpty);
    });

    test('a task cancelled by another process while it fails is not '
        'saved again', () async {
      final gate = Completer<void>();
      final owner = build(plan: ShardPlan(total: 2, ids: [0]))
        ..handle('a', (_) async {
          await gate.future;
          throw StateError('boom');
        });
      await owner.at(clock, 'a', id: 'one');
      await owner.start();
      await pumpEventQueue();

      await process([1], total: 2).cancel('one');
      gate.complete();
      await pumpEventQueue();

      expect(await storage.readAll('scheduler/'), isEmpty);
    });

    test('a task that failed does not run again before it is saved', () async {
      final slow = _SlowReads(storage);
      final reading = Completer<void>();
      var runs = 0;
      final owner =
          build(
              plan: ShardPlan(total: 2, ids: [0]),
              from: slow,
            )
            ..handle('a', (_) {
              runs++;
              slow.gate = reading.future;
              throw StateError('boom');
            })
            ..handle('b', (_) {});
      await owner.at(clock, 'a', id: 'one');
      await owner.start();
      await pumpEventQueue();
      expect(runs, 1);

      await owner.after(const Duration(minutes: 1), 'b', id: 'other');
      activeTimer().fire();
      reading.complete();
      await pumpEventQueue();

      expect(runs, 1);
    });

    test('a job runs with shard 0, or everywhere when asked', () async {
      for (final id in [0, 1]) {
        final scheduler = process([id]);
        await scheduler.start();
        scheduler
          ..every(const Duration(minutes: 1), () => ran.add('$id'), name: 'x')
          ..daily(hour: 1, run: () {}, name: 'y')
          ..every(
            const Duration(minutes: 1),
            () => ran.add('$id everywhere'),
            name: 'z',
            everyProcess: true,
          );
      }
      expect(timers.where((timer) => timer.active), hasLength(4));

      clock = clock.add(const Duration(minutes: 1));
      for (final timer in timers.where((timer) => timer.active).toList()) {
        timer.fire();
      }

      expect(ran, ['0', '0 everywhere', '1 everywhere']);
    });
  });

  group('dispose', () {
    test('stops the timers and keeps persisted tasks', () async {
      scheduler
        ..handle('a', (_) {})
        ..every(const Duration(minutes: 1), () {}, name: 'x');
      await scheduler.after(const Duration(hours: 1), 'a', id: 'one');
      await scheduler.start();

      await scheduler.dispose();

      expect(timers.where((timer) => timer.active), isEmpty);
      expect(await storage.read('scheduler/one'), isNotNull);
    });

    test('waits for a running handler', () async {
      final gate = Completer<void>();
      scheduler.handle('a', (_) => gate.future);
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();

      var done = false;
      final disposing = scheduler.dispose().then((_) => done = true);
      await pumpEventQueue();
      expect(done, isFalse);

      gate.complete();
      await disposing;
      expect(await storage.read('scheduler/one'), isNull);
    });

    test('gives up on a handler that never ends', () async {
      scheduler.handle('a', (_) => Completer<void>().future);
      await scheduler.at(clock, 'a', id: 'one');
      await scheduler.start();

      await scheduler.dispose();

      expect(logger.warnings, isNotEmpty);
      expect(await storage.read('scheduler/one'), isNotNull);
    });
  });
}
