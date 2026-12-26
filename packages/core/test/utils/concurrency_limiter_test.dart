import 'dart:async';

import 'package:mineral/src/domains/common/utils/concurrency_limiter.dart';
import 'package:test/test.dart';

void main() {
  test('runs at most `max` tasks at once, in the order they came', () async {
    final limiter = ConcurrencyLimiter(2);
    final gates = [for (var i = 0; i < 4; i++) Completer<int>()];
    final started = <int>[];

    final results = [
      for (final (i, gate) in gates.indexed)
        limiter.run(() {
          started.add(i);
          return gate.future;
        }),
    ];
    await pumpEventQueue();
    expect(started, [0, 1]);

    gates[1].complete(1);
    await pumpEventQueue();
    expect(started, [0, 1, 2]);

    for (final (i, gate) in gates.indexed) {
      if (!gate.isCompleted) {
        gate.complete(i);
      }
    }
    expect(await Future.wait(results), [0, 1, 2, 3]);
  });

  test('a failed task gives its place back and keeps its error', () async {
    final limiter = ConcurrencyLimiter(1);

    final failed = limiter.run<int>(() async => throw StateError('boom'));
    final next = limiter.run(() async => 2);

    await expectLater(failed, throwsStateError);
    expect(await next, 2);
    expect(await limiter.run(() async => 3), 3);
  });
}
