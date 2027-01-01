import 'dart:async';
import 'dart:convert';

import 'package:mineral/contracts.dart';

/// Keeps the bot running while its cache is down: a read finds nothing and a
/// write is dropped.
///
/// The entries may be out of date after a dropped write, so the cache is
/// cleared before its first use once it is back.
final class OutageTolerantCache implements CacheProviderContract {
  final CacheProviderContract _cache;
  final LoggerContract _logger;

  bool _isAvailable = true;
  bool _hasDroppedWrites = false;
  Future<void>? _recovery;

  OutageTolerantCache(this._cache, this._logger);

  /// Whether the last command sent to the cache succeeded.
  bool get isAvailable => _isAvailable;

  @override
  String get name => _cache.name;

  @override
  CacheConfig get config => _cache.config;

  @override
  set config(CacheConfig value) => _cache.config = value;

  @override
  FutureOr<void> init() => _cache.init();

  @override
  FutureOr<void> dispose() => _cache.dispose();

  @override
  FutureOr<bool> getHealth() => _cache.getHealth();

  @override
  Future<int> length() => _read(_cache.length, orElse: 0);

  @override
  Future<Map<String, dynamic>> inspect() =>
      _read(_cache.inspect, orElse: const {});

  @override
  Future<Map<String, dynamic>?> get(String? key) =>
      _read(() => _cache.get(key), orElse: null);

  @override
  Future<List<Map<String, dynamic>?>> getMany(List<String> keys) =>
      _read(() => _cache.getMany(keys), orElse: List.filled(keys.length, null));

  @override
  Future<Map<String, dynamic>> getOrFail(
    String key, {
    Exception Function()? onFail,
  }) async =>
      await get(key) ??
      (throw (onFail?.call() ?? Exception('Key $key not found')));

  @override
  Future<Map<String, dynamic>> whereKeyStartsWith(String prefix) => _read(
    () async => await _cache.whereKeyStartsWith(prefix) ?? const {},
    orElse: const {},
  );

  @override
  Future<Map<String, dynamic>> whereKeyStartsWithOrFail(
    String prefix, {
    Exception Function()? onFail,
  }) async {
    final entries = await whereKeyStartsWith(prefix);
    return entries.isEmpty
        ? throw (onFail?.call() ?? Exception('No keys found'))
        : entries;
  }

  @override
  Future<bool> has(String key) => _read(() => _cache.has(key), orElse: false);

  @override
  Future<void> put<T>(String key, T object, {Duration? ttl}) =>
      _write(() => _cache.put(key, object, ttl: ttl));

  @override
  Future<void> putMany<T>(Map<String, T> object, {Duration? ttl}) =>
      _write(() => _cache.putMany(object, ttl: ttl));

  @override
  Future<void> remove(String key) => _write(() => _cache.remove(key));

  @override
  Future<void> removeMany(List<String> key) =>
      _write(() => _cache.removeMany(key));

  @override
  Future<void> clear() => _write(_cache.clear);

  Future<T> _read<T>(
    FutureOr<T> Function() command, {
    required T orElse,
  }) async {
    try {
      return await _run(command);
    } on Object catch (e) {
      if (e is JsonUnsupportedObjectError) {
        rethrow;
      }
      _lost(e);
      return orElse;
    }
  }

  Future<void> _write(FutureOr<void> Function() command) async {
    try {
      await _run(command);
    } on Object catch (e) {
      if (e is JsonUnsupportedObjectError) {
        rethrow;
      }
      _hasDroppedWrites = true;
      _lost(e);
    }
  }

  Future<T> _run<T>(FutureOr<T> Function() command) async {
    if (_hasDroppedWrites || _recovery != null) {
      await (_recovery ??= _recover().whenComplete(() => _recovery = null));
    }
    final result = await command();
    if (!_isAvailable) {
      _isAvailable = true;
      _logger.info('The $name cache is back');
    }
    return result;
  }

  Future<void> _recover() async {
    _hasDroppedWrites = false;
    try {
      await _cache.clear();
    } on Object {
      _hasDroppedWrites = true;
      rethrow;
    }
  }

  void _lost(Object error) {
    if (_isAvailable) {
      _isAvailable = false;
      _logger.error('The $name cache is down, the bot runs without it: $error');
    }
  }
}
