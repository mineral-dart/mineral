import 'dart:async';

import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/storage/storage_contract.dart';

/// Settings of type [T] for each guild.
final class GuildStore<T> {
  static final RegExp _validName = RegExp(r'^[a-z0-9_-]+$');

  final StorageContract _storage;
  final String _name;
  final T Function(Map<String, dynamic> json) _decode;
  final Map<String, dynamic> Function(T value) _encode;
  final T Function() _defaults;

  static final Expando<Map<String, Future<void>>> _tailsByStorage = Expando();
  final Map<String, Future<void>> _tails;

  GuildStore(
    StorageContract storage, {
    required String name,
    required T Function(Map<String, dynamic> json) decode,
    required Map<String, dynamic> Function(T value) encode,
    required T Function() defaults,
  }) : _storage = storage,
       _tails = _tailsByStorage[storage] ??= {},
       _name = name,
       _decode = decode,
       _encode = encode,
       _defaults = defaults {
    if (!_validName.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'must match ^[a-z0-9_-]+\$');
    }
  }

  /// The settings of [guildId], or the defaults when nothing is stored.
  Future<T> get(Snowflake guildId) => _fetch(_key(guildId));

  Future<void> set(Snowflake guildId, T value) {
    final key = _key(guildId);
    return _locked(key, () => _storage.write(key, _encode(value)));
  }

  /// Applies [change] to the current settings. Concurrent updates of the same
  /// guild run one after the other.
  Future<T> update(Snowflake guildId, FutureOr<T> Function(T current) change) {
    final key = _key(guildId);
    return _locked(key, () async {
      final next = await change(await _fetch(key));
      await _storage.write(key, _encode(next));
      return next;
    });
  }

  Future<void> delete(Snowflake guildId) {
    final key = _key(guildId);
    return _locked(key, () => _storage.delete(key));
  }

  String _key(Snowflake guildId) => 'guilds/${guildId.value}/$_name';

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
