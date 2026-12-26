import 'dart:async';
import 'dart:collection';

/// Runs at most [max] tasks at the same time and queues the others.
final class ConcurrencyLimiter {
  final int max;
  final Queue<Completer<void>> _waiting = Queue();
  int _running = 0;

  ConcurrencyLimiter(this.max);

  Future<T> run<T>(Future<T> Function() task) async {
    if (_running < max) {
      _running++;
    } else {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    }

    try {
      return await task();
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}
