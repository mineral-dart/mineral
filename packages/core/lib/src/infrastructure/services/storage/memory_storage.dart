import 'dart:convert';

import 'package:mineral/src/domains/storage/storage_contract.dart';

/// Storage kept in memory: everything is lost when the process stops.
///
/// Values are copied in and out, so a caller cannot change the store by
/// mutating a map, and a value that is not JSON fails on [write].
final class MemoryStorage implements StorageContract {
  final Map<String, String> _entries = {};

  @override
  Future<void> init() async {}

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final raw = _entries[key];
    return raw == null ? null : _decode(raw);
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix) async {
    return {
      for (final entry in _entries.entries)
        if (entry.key.startsWith(prefix)) entry.key: _decode(entry.value),
    };
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    _entries[key] = jsonEncode(value);
  }

  @override
  Future<void> delete(String key) async {
    _entries.remove(key);
  }

  @override
  Future<void> deleteAll(String prefix) async {
    _entries.removeWhere((key, _) => key.startsWith(prefix));
  }

  @override
  Future<void> dispose() async {}

  Map<String, dynamic> _decode(String raw) =>
      jsonDecode(raw) as Map<String, dynamic>;
}
