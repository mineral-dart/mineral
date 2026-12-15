import 'package:redis/redis.dart';

/// Minimal Redis wire abstraction used by the provider.
abstract interface class RedisTransport {
  Future<void> connect(String host, int port, {required bool tls});

  Future<dynamic> send(List<Object?> command);

  Future<void> close();
}

/// Transport backed by a real socket through `package:redis`.
final class SocketRedisTransport implements RedisTransport {
  final RedisConnection _connection = RedisConnection();

  Command? _command;

  @override
  Future<void> connect(String host, int port, {required bool tls}) async {
    _command = tls
        ? await _connection.connectSecure(host, port)
        : await _connection.connect(host, port);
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
  Future<void> close() => _connection.close();
}
