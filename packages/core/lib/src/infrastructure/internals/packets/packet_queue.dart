import 'dart:async';

import 'package:mineral/contracts.dart';

/// Handles the packets that share a key, such as a guild, in the order they
/// came.
///
/// Packets with different keys never wait for each other.
final class PacketQueue {
  final LoggerContract _logger;

  /// How long one packet can hold the next ones. A slow answer from the cache
  /// or from Discord must not stop a guild for good.
  final Duration maxHold;

  final Map<String, Future<void>> _tails = {};
  bool _disposed = false;

  PacketQueue({
    required LoggerContract logger,
    this.maxHold = const Duration(seconds: 10),
  }) : _logger = logger;

  /// Runs [task] once the tasks that hold [key] are done.
  ///
  /// With [holds], the next tasks of [key] wait for this one. Without it, a
  /// slow [task] delays nothing.
  Future<void> run(
    String key,
    FutureOr<void> Function() task, {
    required bool holds,
  }) {
    final previous = _tails[key];
    final done = previous == null
        ? Future<void>.sync(task)
        : previous.then((_) => _disposed ? null : task());

    if (holds) {
      final started = previous ?? Future<void>.value();
      final tail = started.then((_) => _release(key, done));
      _tails[key] = tail;
      unawaited(
        tail.whenComplete(() {
          if (identical(_tails[key], tail)) {
            _tails.remove(key);
          }
        }),
      );
    }
    return done;
  }

  Future<void> _release(String key, Future<void> done) => done
      .then<void>((_) {}, onError: (Object _) {})
      .timeout(
        maxHold,
        onTimeout: () => _logger.warn(
          'A packet of $key is still running after ${maxHold.inSeconds}s, '
          'the next ones no longer wait for it',
        ),
      );

  /// Drops the tasks that have not started.
  void dispose() {
    _disposed = true;
    _tails.clear();
  }
}
