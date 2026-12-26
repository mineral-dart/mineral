import 'dart:async';

import 'package:mineral/src/infrastructure/internals/packets/packet_queue.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

void main() {
  late FakeLogger logger;
  late PacketQueue queue;
  late List<String> started;

  setUp(() {
    logger = FakeLogger();
    queue = PacketQueue(
      logger: logger,
      maxHold: const Duration(milliseconds: 30),
    );
    started = [];
  });

  Future<void> run(
    String key,
    String name, {
    Future<void>? until,
    bool holds = true,
  }) => queue.run(key, () {
    started.add(name);
    return until;
  }, holds: holds);

  test('starts a task at once when nothing holds its key', () {
    unawaited(run('a', 'first'));

    expect(started, ['first']);
  });

  test('a holding task delays the next ones of its key only', () async {
    final gate = Completer<void>();
    unawaited(run('a', 'a1', until: gate.future));
    unawaited(run('a', 'a2'));
    unawaited(run('a', 'a3', holds: false));
    unawaited(run('b', 'b1'));
    await pumpEventQueue();
    expect(started, ['a1', 'b1']);

    gate.complete();
    await pumpEventQueue();
    expect(started, ['a1', 'b1', 'a2', 'a3']);
  });

  test('a task that does not hold delays nothing', () async {
    unawaited(run('a', 'a1', until: Completer<void>().future, holds: false));
    unawaited(run('a', 'a2'));
    await pumpEventQueue();

    expect(started, ['a1', 'a2']);
  });

  test('a failed task releases its key and keeps its error', () async {
    final failed = queue.run(
      'a',
      () async => throw StateError('boom'),
      holds: true,
    );
    final next = run('a', 'a2');

    await expectLater(failed, throwsStateError);
    await next;
    expect(started, ['a2']);
  });

  test('a stuck task releases its key after a while', () async {
    unawaited(run('a', 'a1', until: Completer<void>().future));
    unawaited(run('a', 'a2', until: Completer<void>().future));
    final last = run('a', 'a3');
    await pumpEventQueue();
    expect(started, ['a1']);

    await last;
    expect(started, ['a1', 'a2', 'a3']);
    expect(logger.warnings, hasLength(2));
  });

  test('dispose drops the tasks that have not started', () async {
    final gate = Completer<void>();
    unawaited(run('a', 'a1', until: gate.future));
    unawaited(run('a', 'a2'));

    queue.dispose();
    gate.complete();
    await pumpEventQueue();

    expect(started, ['a1']);
  });
}
