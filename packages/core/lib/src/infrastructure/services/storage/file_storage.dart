import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/domains/storage/storage_contract.dart';

/// Storage kept in a single JSON file.
///
/// ```dart
/// ClientBuilder().setStorage((env) => FileStorage('data/bot.json'));
/// ```
///
/// The file is read once by [init]. Writes are saved one at a time and
/// atomically (temporary file, then rename); changes made while a save is
/// running are grouped into one more save.
///
/// Only one process may use a given file.
final class FileStorage implements StorageContract {
  final File _file;
  Map<String, Map<String, dynamic>>? _entries;

  int _requested = 0;
  int _saved = 0;
  Future<void>? _worker;
  final List<(int, Completer<void>)> _waiters = [];

  /// The folder of [path] is created when it does not exist.
  FileStorage(String path) : _file = File(path);

  @override
  Future<void> init() async {
    await _file.parent.create(recursive: true);
    _entries = await _load();
  }

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final entry = _store[key];
    return entry == null ? null : _copy(entry);
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix) async {
    return {
      for (final entry in _store.entries)
        if (entry.key.startsWith(prefix)) entry.key: _copy(entry.value),
    };
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    _store[key] = _copy(value);
    await _save();
  }

  @override
  Future<void> delete(String key) async {
    if (_store.remove(key) != null) {
      await _save();
    }
  }

  @override
  Future<void> deleteAll(String prefix) async {
    final store = _store;
    final before = store.length;
    store.removeWhere((key, _) => key.startsWith(prefix));
    if (store.length != before) {
      await _save();
    }
  }

  @override
  Future<void> dispose() async {
    await _worker;
  }

  Map<String, Map<String, dynamic>> get _store {
    return _entries ??
        (throw StateError('FileStorage used before init(): ${_file.path}'));
  }

  Map<String, dynamic> _copy(Map<String, dynamic> value) =>
      jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

  Future<Map<String, Map<String, dynamic>>> _load() async {
    if (!await _file.exists()) {
      return {};
    }

    final content = await _file.readAsString();
    return content.trim().isEmpty ? {} : _parse(content);
  }

  Map<String, Map<String, dynamic>> _parse(String content) {
    try {
      final decoded = jsonDecode(content) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          entry.key: entry.value as Map<String, dynamic>,
      };
    } on Object catch (error) {
      throw FormatException('Corrupt storage file ${_file.path}: $error');
    }
  }

  Future<void> _save() {
    final completer = Completer<void>();
    _waiters.add((++_requested, completer));
    _worker ??= _drain();
    return completer.future;
  }

  Future<void> _drain() async {
    while (_saved < _requested) {
      final target = _requested;
      final snapshot = jsonEncode(_store);
      Object? error;
      StackTrace? stackTrace;

      try {
        await _writeAtomically(snapshot);
      } on Object catch (e, s) {
        error = e;
        stackTrace = s;
      }

      _saved = target;
      _settle(target, error, stackTrace);
    }
    _worker = null;
  }

  void _settle(int target, Object? error, StackTrace? stackTrace) {
    final done = _waiters.where((waiter) => waiter.$1 <= target).toList();
    _waiters.removeWhere((waiter) => waiter.$1 <= target);

    for (final (_, completer) in done) {
      if (error == null) {
        completer.complete();
      } else {
        completer.completeError(error, stackTrace);
      }
    }
  }

  Future<void> _writeAtomically(String content) async {
    final temporary = File('${_file.path}.tmp');
    final handle = await temporary.open(mode: FileMode.write);

    try {
      await handle.writeString(content);
      await handle.flush();
    } finally {
      await handle.close();
    }

    await temporary.rename(_file.path);
  }
}
