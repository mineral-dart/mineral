import 'package:redis/redis.dart';

/// Minimal Redis wire abstraction used by the provider.
abstract interface class RedisTransport {
  /// Opens the connection. [send] fails before it.
  Future<void> connect(String host, int port, {required bool tls});

  /// Sends a command, such as `['GET', 'key']`, and returns the answer of Redis.
  Future<dynamic> send(List<Object?> command);

  /// Closes the connection.
  Future<void> close();
}

/// Transport backed by a real socket through `package:redis`.
final class SocketRedisTransport implements RedisTransport {
  final RedisConnection _connection = RedisConnection();

  Command? _command;

  bool _isClosed = false;

  @override
  Future<void> connect(String host, int port, {required bool tls}) async {
    _command = tls
        ? await _connection.connectSecure(host, port)
        : await _connection.connect(host, port);
    if (_isClosed) {
      await _connection.close();
    }
  }

  @override
  Future<dynamic> send(List<Object?> command) {
    final active = _command;
    if (active == null) {
      throw StateError('Redis transport is not connected');
    }
    return active.send_object(command);
  }

  @override
  Future<void> close() async {
    _isClosed = true;
    if (_command != null) {
      await _connection.close();
    }
  }
}
