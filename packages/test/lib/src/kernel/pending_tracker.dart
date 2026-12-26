import 'dart:async';

final class PendingTracker {
  final Set<Future<void>> _pending = {};

  /// Number of event and component handlers called so far.
  int handlerCalls = 0;

  void track(Future<Object?> future) {
    final safe = future.then<void>((_) {}, onError: (Object _) {});
    _pending.add(safe);
    unawaited(safe.whenComplete(() => _pending.remove(safe)));
  }

  Future<void> settle() async {
    var idleTurns = 0;
    while (idleTurns < 2) {
      await Future<void>.delayed(Duration.zero);
      if (_pending.isNotEmpty) {
        await Future.wait(List.of(_pending));
        idleTurns = 0;
      } else {
        idleTurns++;
      }
    }
  }
}
