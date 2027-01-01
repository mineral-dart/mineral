import 'dart:async';

import 'package:mineral_cache/src/providers/redis/redis_commands.dart';
import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';
import 'package:redis/redis.dart' show RedisError;

/// A connection that is opened again when it is lost.
///
/// A command that fails with the connection is sent again only when it is
/// idempotent, or when the caller says so with `replayable`. The connection of
/// a command that failed or timed out is closed, so that a late reply is never
/// read as the answer to another command.
///
/// While Redis is unreachable, the commands fail without trying to connect for
/// a short time.
final class RedisSession {
  static const Duration _coolDown = Duration(seconds: 1);

  final RedisSettings settings;

  final String? _password;

  final RedisTransport Function() _createTransport;

  final Future<void> Function(RedisTransport transport)? _prepare;

  final Duration _timeout;

  RedisTransport? _transport;

  Future<RedisTransport>? _connection;

  DateTime? _retryAfter;

  bool _isClosed = false;

  /// [prepare] runs on every new connection, once it is authenticated.
  RedisSession(
    this.settings, {
    required String? password,
    required RedisTransport Function() transport,
    Future<void> Function(RedisTransport transport)? prepare,
    Duration timeout = const Duration(seconds: 10),
  }) : _password = password,
       _createTransport = transport,
       _prepare = prepare,
       _timeout = timeout;

  Future<void> open() => _connect();

  Future<dynamic> send(List<Object?> command, {bool replayable = false}) async {
    final transport = _transport ?? await _reconnect();
    try {
      return await _attempt(transport, command);
    } on RedisError {
      rethrow;
    } on Object {
      if (_isClosed || !(replayable || isIdempotent(command))) {
        rethrow;
      }
    }
    return _attempt(await _reconnect(), command);
  }

  Future<void> close() async {
    _isClosed = true;
    final transport = _transport;
    _transport = null;
    await transport?.close();
  }

  Future<dynamic> _attempt(
    RedisTransport transport,
    List<Object?> command,
  ) async {
    try {
      return await transport.send(command).timeout(_timeout);
    } on RedisError {
      rethrow;
    } on Object {
      _drop(transport);
      rethrow;
    }
  }

  void _drop(RedisTransport transport) {
    if (identical(transport, _transport)) {
      _transport = null;
    }
    transport.close().ignore();
  }

  Future<RedisTransport> _reconnect() {
    if (_isClosed) {
      return Future.error(StateError('Redis is closed'));
    }
    if (_transport case final transport?) {
      return Future.value(transport);
    }
    if (_connection == null && _isCoolingDown) {
      return Future.error(StateError('Redis is unreachable'));
    }
    return _connect();
  }

  bool get _isCoolingDown => switch (_retryAfter) {
    final DateTime retryAfter => DateTime.now().isBefore(retryAfter),
    null => false,
  };

  Future<RedisTransport> _connect() =>
      _connection ??= _open().whenComplete(() => _connection = null);

  Future<RedisTransport> _open() async {
    if (_isClosed) {
      throw StateError('Redis is closed');
    }

    final transport = _createTransport();
    try {
      await transport
          .connect(settings.host, settings.port, tls: settings.tls)
          .timeout(_timeout);
      if (_password case final password?) {
        await transport.send(['AUTH', password]).timeout(_timeout);
      }
      if (settings.db != 0) {
        await transport.send(['SELECT', settings.db]).timeout(_timeout);
      }
      await _prepare?.call(transport).timeout(_timeout);
      if (_isClosed) {
        throw StateError('Redis is closed');
      }
    } on Object {
      _retryAfter = DateTime.now().add(_coolDown);
      transport.close().ignore();
      rethrow;
    }

    _retryAfter = null;
    _transport = transport;
    return transport;
  }
}
