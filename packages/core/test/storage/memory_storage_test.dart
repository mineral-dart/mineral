import 'package:mineral/src/infrastructure/services/storage/memory_storage.dart';
import 'package:test/test.dart';

void main() {
  late MemoryStorage storage;

  setUp(() async {
    storage = MemoryStorage();
    await storage.init();
  });

  test('reads back what was written', () async {
    await storage.write('a/1', {'x': 1});

    expect(await storage.read('a/1'), {'x': 1});
    expect(await storage.read('a/2'), isNull);
  });

  test('readAll returns the entries under a prefix', () async {
    await storage.write('a/1', {'x': 1});
    await storage.write('a/2', {'x': 2});
    await storage.write('b/1', {'x': 3});

    expect(await storage.readAll('a/'), {
      'a/1': {'x': 1},
      'a/2': {'x': 2},
    });
  });

  test('delete and deleteAll remove entries', () async {
    await storage.write('a/1', {'x': 1});
    await storage.write('a/2', {'x': 2});
    await storage.write('b/1', {'x': 3});

    await storage.delete('a/1');
    expect(await storage.read('a/1'), isNull);

    await storage.deleteAll('a/');
    expect(await storage.readAll('a/'), isEmpty);
    expect(await storage.read('b/1'), {'x': 3});
  });

  test('copies values in and out', () async {
    final input = <String, dynamic>{
      'list': [1],
    };
    await storage.write('k', input);
    (input['list'] as List).add(2);

    final output = (await storage.read('k'))!;
    (output['list'] as List).add(3);

    expect(await storage.read('k'), {
      'list': [1],
    });
  });

  test('rejects a value that is not JSON', () async {
    await expectLater(
      storage.write('k', {'x': Object()}),
      throwsA(isA<Object>()),
    );
    expect(await storage.read('k'), isNull);
  });
}
