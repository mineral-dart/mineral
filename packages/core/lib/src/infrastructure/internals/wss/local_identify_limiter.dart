import 'package:mineral/contracts.dart';

/// Spaces the sessions of the shards of one process.
final class LocalIdentifyLimiter({
  final Duration _window = IdentifyLimiterContract.window,
}) implements IdentifyLimiterContract {
  final Stopwatch _clock = Stopwatch()..start();
  final Map<int, Duration> _freeAt = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> acquire(int key) async {
    final now = _clock.elapsed;
    final freeAt = _freeAt[key] ?? now;
    final turn = freeAt > now ? freeAt : now;
    _freeAt[key] = turn + _window;
    if (turn > now) {
      await Future<void>.delayed(turn - now);
    }
  }

  @override
  Future<void> dispose() async {}
}
