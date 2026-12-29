import 'dart:async';

import 'package:mineral/src/api/common/message.dart';

/// The answers that handlers wait for.
final class PendingWaits {
  final List<_Wait<Object>> _open = [];
  bool _isDisposed = false;
  int _answered = 0;

  int get count => _open.length;

  /// Number of answers that a handler got so far.
  int get answered => _answered;

  bool get expectsMessage => _open.any((wait) => wait is _Wait<BaseMessage>);

  /// Waits for the first answer of type [T] that [matches].
  ///
  /// Returns `null` after [timeout], or when the client is disposed.
  Future<T?> open<T extends Object>(
    bool Function(T answer) matches, {
    required Duration timeout,
  }) async {
    if (_isDisposed) {
      throw StateError('The client is disposed: no answer can arrive.');
    }

    final wait = _Wait<T>(matches);
    _open.add(wait);
    try {
      return await wait.answer.future.timeout(timeout, onTimeout: () => null);
    } finally {
      _open.remove(wait);
    }
  }

  /// Gives [answer] to the most recent wait that matches it. Returns whether
  /// there was one.
  bool resolve<T extends Object>(T answer) {
    for (final wait in _open.reversed.whereType<_Wait<T>>().toList()) {
      if (wait.accept(answer)) {
        _open.remove(wait);
        _answered++;
        return true;
      }
    }
    return false;
  }

  void dispose() {
    _isDisposed = true;
    for (final wait in _open) {
      wait.answer.complete();
    }
    _open.clear();
  }
}

final class _Wait<T extends Object> {
  final bool Function(T answer) _matches;
  final Completer<T?> answer = Completer();

  _Wait(this._matches);

  bool accept(T value) {
    try {
      if (!_matches(value)) {
        return false;
      }
      answer.complete(value);
    } on Object catch (error, stackTrace) {
      answer.completeError(error, stackTrace);
    }
    return true;
  }
}
