import 'dart:collection';

/// Lets at most [limit] sends out in any sliding [window].
///
/// Discord closes a gateway connection that sends more than 120 commands in 60
/// seconds. The last [reserve] sends of a window are for the urgent ones: a
/// heartbeat that waits for the others would cost the connection.
final class SendRateLimiter({
  final int limit = 120,
  final int reserve = 5,
  final Duration window = const Duration(seconds: 60),
  Duration Function()? elapsed,
}) {
  final Duration Function() _elapsed = elapsed ?? _monotonicClock();

  final Queue<Duration> _sent = Queue<Duration>();

  /// Returns null and counts a send when one may go out now, otherwise how long
  /// to wait before asking again.
  Duration? acquire({bool isUrgent = false}) {
    final now = _elapsed();
    while (_sent.isNotEmpty && now - _sent.first > window) {
      _sent.removeFirst();
    }
    final allowed = isUrgent ? limit : limit - reserve;
    if (_sent.length < allowed) {
      _sent.add(now);
      return null;
    }
    final blocking = _sent.elementAt(_sent.length - allowed);
    return blocking + window - now + const Duration(milliseconds: 1);
  }

  void reset() => _sent.clear();
}

Duration Function() _monotonicClock() {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
}
