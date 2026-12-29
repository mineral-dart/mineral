import 'dart:async';

final class PendingTracker {
  final Set<Future<void>> _pending = {};

  /// Number of answers that handlers wait for.
  final int Function() _openWaits;

  PendingTracker(this._openWaits);

  /// Number of event and component handlers called so far.
  int handlerCalls = 0;

  void track(Future<Object?> future) {
    final safe = future.then<void>((_) {}, onError: (Object _) {});
    _pending.add(safe);
    unawaited(safe.whenComplete(() => _pending.remove(safe)));
  }

  /// Completes when every handler is done, or waits for an answer.
  Future<void> settle() async {
    var idleTurns = 0;
    while (idleTurns < 2) {
      await Future<void>.delayed(Duration.zero);
      if (_pending.length <= _openWaits()) {
        idleTurns++;
        continue;
      }

      idleTurns = 0;
      await Future.any([
        Future.wait(List.of(_pending)),
        Future<void>.delayed(const Duration(milliseconds: 1)),
      ]);
    }
  }
}
