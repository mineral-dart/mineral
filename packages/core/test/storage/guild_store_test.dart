import 'dart:async';

import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/storage/guild_store.dart';
import 'package:mineral/src/infrastructure/services/storage/memory_storage.dart';
import 'package:test/test.dart';

void main() {
  late MemoryStorage storage;
  late GuildStore<int> store;
  final guild = Snowflake('1');

  GuildStore<int> build({String name = 'counter'}) {
    return GuildStore<int>(
      storage,
      name: name,
      decode: (json) => json['n'] as int,
      encode: (value) => {'n': value},
      defaults: () => 0,
    );
  }

  setUp(() {
    storage = MemoryStorage();
    store = build();
  });

  test('get returns the defaults when nothing is stored', () async {
    expect(await store.get(guild), 0);
  });

  test('set then get, under guilds/<id>/<name>', () async {
    await store.set(guild, 5);

    expect(await store.get(guild), 5);
    expect(await storage.read('guilds/1/counter'), {'n': 5});
    expect(await store.get(Snowflake('2')), 0);
  });

  test('delete brings back the defaults', () async {
    await store.set(guild, 5);
    await store.delete(guild);

    expect(await store.get(guild), 0);
  });

  test('update returns the new value', () async {
    expect(await store.update(guild, (current) => current + 2), 2);
    expect(await store.get(guild), 2);
  });

  test('concurrent updates of one guild run one after the other', () async {
    final gate = Completer<void>();

    final slow = store.update(guild, (current) async {
      await gate.future;
      return current + 1;
    });
    final fast = store.update(guild, (current) => current + 10);

    gate.complete();
    await Future.wait([slow, fast]);

    expect(await store.get(guild), 11);
  });

  test('two stores of one name do not lose an update', () async {
    final gate = Completer<void>();

    final slow = store.update(guild, (current) async {
      await gate.future;
      return current + 1;
    });
    final fast = build().update(guild, (current) => current + 10);

    gate.complete();
    await Future.wait([slow, fast]);

    expect(await store.get(guild), 11);
  });

  test('a failing update does not block the next one', () async {
    final failing = store.update(guild, (_) => throw StateError('boom'));
    await expectLater(failing, throwsStateError);

    expect(await store.update(guild, (current) => current + 1), 1);
  });

  test('rejects an invalid name', () {
    for (final name in ['', 'Upper', 'a/b', 'a b']) {
      expect(() => build(name: name), throwsArgumentError, reason: name);
    }
    expect(() => build(name: 'ok_name-1'), returnsNormally);
  });
}
