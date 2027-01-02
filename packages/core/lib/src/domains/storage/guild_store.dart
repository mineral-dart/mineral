import 'dart:async';

import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/storage/storage_contract.dart';

/// Settings of type [T] for each guild.
final class GuildStore<T>(
  final StorageContract _storage, {
  required final String _name,
  required final T Function(Map<String, dynamic> json) _decode,
  required final Map<String, dynamic> Function(T value) _encode,
  required final T Function() _defaults,
}) {
  static final RegExp _validName = RegExp(r'^[a-z0-9_-]+$');

  static final Expando<Map<String, Future<void>>> _tailsByStorage = Expando();
  final Map<String, Future<void>> _tails = _tailsByStorage[_storage] ??= {};

  this {
    if (!_validName.hasMatch(_name)) {
      throw ArgumentError.value(_name, 'name', 'must match ^[a-z0-9_-]+\$');
    }
  }

  /// The settings of [guildId], or the defaults when nothing is stored.
  Future<T> get(Object guildId) => _fetch(_key(guildId));

  Future<void> set(Object guildId, T value) {
    final key = _key(guildId);
    return _locked(key, () => _storage.write(key, _encode(value)));
  }

  /// Applies [change] to the current settings. Concurrent updates of the same
  /// guild run one after the other.
  Future<T> update(Object guildId, FutureOr<T> Function(T current) change) {
    final key = _key(guildId);
    return _locked(key, () async {
      final next = await change(await _fetch(key));
      await _storage.write(key, _encode(next));
      return next;
    });
  }

  Future<void> delete(Object guildId) {
    final key = _key(guildId);
    return _locked(key, () => _storage.delete(key));
  }

  String _key(Object guildId) =>
      'guilds/${Snowflake.parse(guildId).value}/$_name';

  Future<T> _fetch(String key) async {
    final json = await _storage.read(key);
    return json == null ? _defaults() : _decode(json);
  }

  Future<R> _locked<R>(String key, Future<R> Function() action) {
    final previous = _tails[key] ?? Future<void>.value();
    final result = previous.then((_) => action());
    final tail = result.then((_) {}, onError: (_) {});

    _tails[key] = tail;
    unawaited(
      tail.then((_) {
        if (identical(_tails[key], tail)) {
          _tails.remove(key);
        }
      }),
    );

    return result;
  }
}
