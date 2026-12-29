import 'dart:async';

import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';
import 'package:redis/redis.dart' show RedisError;

/// A connection that is opened again when it is lost.
///
/// A command that failed with the connection is sent again: it must be safe to
/// run twice.
final class RedisSession {
  static const Duration _timeout = Duration(seconds: 10);

  final RedisSettings settings;

  final String? _password;

  final RedisTransport Function() _createTransport;

  RedisTransport? _transport;

  Future<void>? _connection;

  bool _isClosed = false;

  RedisSession(
    this.settings, {
    required String? password,
    required RedisTransport Function() transport,
  }) : _password = password,
       _createTransport = transport;

  Future<void> open() =>
      _connection ??= _open().whenComplete(() => _connection = null);

  Future<dynamic> send(List<Object?> command) async {
    final transport = _transport;
    if (transport == null || _isClosed) {
      throw StateError('Redis is not connected');
    }

    try {
      return await transport.send(command).timeout(_timeout);
    } on RedisError {
      rethrow;
    } on Object {
      if (_isClosed) {
        rethrow;
      }
      if (identical(transport, _transport)) {
        await open();
      }
      return _transport!.send(command).timeout(_timeout);
    }
  }

  Future<void> close() async {
    _isClosed = true;
    await _transport?.close();
  }

  Future<void> _open() async {
    final transport = _createTransport();
    await transport
        .connect(settings.host, settings.port, tls: settings.tls)
        .timeout(_timeout);
    if (_password case final password?) {
      await transport.send(['AUTH', password]);
    }
    if (settings.db != 0) {
      await transport.send(['SELECT', settings.db]);
    }
    _transport = transport;
  }
}
