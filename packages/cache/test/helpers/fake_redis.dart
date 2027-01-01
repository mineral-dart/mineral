import 'dart:async';
import 'dart:io';

import 'package:mineral_cache/providers/redis.dart';

/// Stored value with insertion order used as a stable SCAN cursor.
final class FakeRedisEntry {
  String value;
  final int sequence;
  final Map<String, String> fields = {};

  FakeRedisEntry(this.value, this.sequence);
}

/// Shared in-memory keyspaces, one per database.
final class FakeRedisStore {
  final Map<int, Map<String, FakeRedisEntry>> _databases = {};
  int _sequence = 0;

  Map<String, FakeRedisEntry> database(int db) =>
      _databases.putIfAbsent(db, () => {});

  void set(int db, String key, String value) {
    final existing = database(db)[key];
    if (existing != null) {
      existing.value = value;
      return;
    }
    database(db)[key] = FakeRedisEntry(value, ++_sequence);
  }

  Map<String, String> hash(int db, String key) =>
      database(db)
          .putIfAbsent(key, () => FakeRedisEntry('', ++_sequence))
          .fields;

  Set<String> keys(int db) => database(db).keys.toSet();

  String? read(int db, String key) => database(db)[key]?.value;
}

/// In-memory Redis subset that records every command it receives.
final class FakeRedisTransport implements RedisTransport {
  final FakeRedisStore store;
  final List<List<Object?>> commands = [];
  final Map<String, int> pxByKey = {};

  int selectedDb = 0;
  bool connected = false;
  bool closed = false;

  /// The connection is lost: every command fails.
  bool dropped = false;

  /// The connection cannot be opened.
  bool refuses = false;

  /// The commands with these names are never answered.
  final Set<String> hanging = {};

  FakeRedisTransport({FakeRedisStore? store})
    : store = store ?? FakeRedisStore();

  Set<String> get keys => store.keys(selectedDb);

  void seed(String key, String value, {int db = 0}) =>
      store.set(db, key, value);

  Iterable<String> get commandNames =>
      commands.map((command) => command.first.toString());

  @override
  Future<void> connect(String host, int port, {required bool tls}) async {
    if (refuses) {
      throw const SocketException('refused');
    }
    connected = true;
  }

  @override
  Future<void> close() async {
    closed = true;
  }

  @override
  Future<dynamic> send(List<Object?> command) async {
    if (dropped) {
      throw const SocketException('closed');
    }
    commands.add(List<Object?>.unmodifiable(command));
    final args = command.map((e) => e.toString()).toList();
    if (hanging.contains(args.first.toUpperCase())) {
      return Completer<void>().future;
    }
    final db = store.database(selectedDb);

    switch (args.first.toUpperCase()) {
      case 'AUTH':
        return 'OK';
      case 'SELECT':
        selectedDb = int.parse(args[1]);
        return 'OK';
      case 'PING':
        return 'PONG';
      case 'SET':
        if (args.contains('NX') && db.containsKey(args[1])) {
          return null;
        }
        store.set(selectedDb, args[1], args[2]);
        final px = args.indexOf('PX');
        if (px != -1) pxByKey[args[1]] = int.parse(args[px + 1]);
        return 'OK';
      case 'PTTL':
        return pxByKey[args[1]] ?? (db.containsKey(args[1]) ? -1 : -2);
      case 'GET':
        return store.read(selectedDb, args[1]);
      case 'MGET':
        return [for (final key in args.skip(1)) store.read(selectedDb, key)];
      case 'MSET':
        for (var i = 1; i < args.length; i += 2) {
          store.set(selectedDb, args[i], args[i + 1]);
        }
        return 'OK';
      case 'DEL' || 'UNLINK':
        var removed = 0;
        for (final key in args.skip(1)) {
          if (db.remove(key) != null) removed++;
        }
        return removed;
      case 'EXISTS':
        return args.skip(1).where(db.containsKey).length;
      case 'DBSIZE':
        return db.length;
      case 'FLUSHDB':
        db.clear();
        return 'OK';
      case 'SCAN':
        return _scan(db, args);
      case 'HSET':
        store.hash(selectedDb, args[1])[args[2]] = args[3];
        return 1;
      case 'HGET':
        return db[args[1]]?.fields[args[2]];
      case 'HDEL':
        final fields = store.hash(selectedDb, args[1]);
        final removed = args.skip(2).map(fields.remove).nonNulls.length;
        if (fields.isEmpty) {
          db.remove(args[1]);
        }
        return removed;
      case 'HSCAN':
        return [
          '0',
          [
            for (final MapEntry(:key, :value)
                in (db[args[1]]?.fields ?? const {}).entries)
              if (globMatch(args[4], key)) ...[key, value],
          ],
        ];
    }

    throw StateError('Unsupported command: ${args.join(' ')}');
  }

  List<Object> _scan(Map<String, FakeRedisEntry> db, List<String> args) {
    final cursor = int.parse(args[1]);
    var match = '*';
    var count = 10;
    for (var i = 2; i < args.length; i += 2) {
      switch (args[i].toUpperCase()) {
        case 'MATCH':
          match = args[i + 1];
        case 'COUNT':
          count = int.parse(args[i + 1]);
        default:
          throw StateError('Unsupported SCAN option: ${args[i]}');
      }
    }

    final ordered = db.entries.where((e) => e.value.sequence > cursor).toList()
      ..sort((a, b) => a.value.sequence.compareTo(b.value.sequence));
    final page = ordered.take(count).toList();
    final exhausted = ordered.length <= count;
    final nextCursor = exhausted ? 0 : page.last.value.sequence;

    return [
      nextCursor.toString(),
      [
        for (final entry in page)
          if (globMatch(match, entry.key)) entry.key,
      ],
    ];
  }
}

bool globMatch(String pattern, String input) => _match(pattern, 0, input, 0);

bool _match(String p, int pi, String s, int si) {
  while (pi < p.length) {
    final c = p[pi];
    switch (c) {
      case '*':
        while (pi < p.length && p[pi] == '*') {
          pi++;
        }
        if (pi == p.length) return true;
        for (var i = si; i <= s.length; i++) {
          if (_match(p, pi, s, i)) return true;
        }
        return false;
      case '?':
        if (si >= s.length) return false;
        pi++;
        si++;
      case '[':
        if (si >= s.length) return false;
        var i = pi + 1;
        final negate = i < p.length && p[i] == '^';
        if (negate) i++;
        var matched = false;
        while (i < p.length && p[i] != ']') {
          if (p[i] == '\\' && i + 1 < p.length) {
            i++;
            if (p[i] == s[si]) matched = true;
            i++;
          } else if (i + 2 < p.length && p[i + 1] == '-' && p[i + 2] != ']') {
            final lo = p.codeUnitAt(i);
            final hi = p.codeUnitAt(i + 2);
            final ch = s.codeUnitAt(si);
            final a = lo < hi ? lo : hi;
            final b = lo < hi ? hi : lo;
            if (ch >= a && ch <= b) matched = true;
            i += 3;
          } else {
            if (p[i] == s[si]) matched = true;
            i++;
          }
        }
        if (matched == negate) return false;
        pi = i < p.length ? i + 1 : i;
        si++;
      case '\\':
        if (pi + 1 < p.length) pi++;
        if (si >= s.length || p[pi] != s[si]) return false;
        pi++;
        si++;
      default:
        if (si >= s.length || c != s[si]) return false;
        pi++;
        si++;
    }
  }
  return si == s.length;
}
