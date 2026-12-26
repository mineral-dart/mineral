import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/infrastructure/services/storage/file_storage.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late File file;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('file_storage_test');
    file = File('${directory.path}/nested/data.json');
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('a missing file is empty and the directory is created', () async {
    final storage = FileStorage(file.path);
    await storage.init();

    expect(file.parent.existsSync(), isTrue);
    expect(await storage.readAll(''), isEmpty);
  });

  test('written data is on disk when the future completes', () async {
    final storage = FileStorage(file.path);
    await storage.init();
    await storage.write('a/1', {'x': 1});

    expect(jsonDecode(file.readAsStringSync()), {
      'a/1': {'x': 1},
    });
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('data survives a new instance', () async {
    final first = FileStorage(file.path);
    await first.init();
    await first.write('a/1', {'x': 1});
    await first.write('a/2', {'x': 2});
    await first.delete('a/1');
    await first.dispose();

    final second = FileStorage(file.path);
    await second.init();

    expect(await second.readAll('a/'), {
      'a/2': {'x': 2},
    });
  });

  test('deleteAll removes by prefix on disk', () async {
    final storage = FileStorage(file.path);
    await storage.init();
    await storage.write('a/1', {'x': 1});
    await storage.write('b/1', {'x': 2});
    await storage.deleteAll('a/');

    expect(jsonDecode(file.readAsStringSync()), {
      'b/1': {'x': 2},
    });
  });

  test('corrupt JSON throws and is never overwritten', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{not json');

    final storage = FileStorage(file.path);

    await expectLater(
      storage.init(),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains(file.path),
        ),
      ),
    );
    expect(file.readAsStringSync(), '{not json');
  });

  test('using it before init throws a StateError', () async {
    final storage = FileStorage(file.path);

    await expectLater(storage.read('k'), throwsStateError);
    await expectLater(storage.write('k', {}), throwsStateError);
    await expectLater(storage.readAll(''), throwsStateError);
  });

  test('a burst of writes completes and ends with the last data', () async {
    final storage = FileStorage(file.path);
    await storage.init();

    await Future.wait([
      for (var i = 0; i < 50; i++) storage.write('k$i', {'i': i}),
    ]);

    final saved = jsonDecode(file.readAsStringSync()) as Map;
    expect(saved.length, 50);
  });

  test('dispose waits for the pending save', () async {
    final storage = FileStorage(file.path);
    await storage.init();

    final pending = storage.write('k', {'x': 1});
    await storage.dispose();

    expect(jsonDecode(file.readAsStringSync()), {
      'k': {'x': 1},
    });
    await pending;
  });

  test('reads return copies', () async {
    final storage = FileStorage(file.path);
    await storage.init();
    await storage.write('k', {
      'list': [1],
    });

    ((await storage.read('k'))!['list'] as List).add(2);

    expect(await storage.read('k'), {
      'list': [1],
    });
  });
}
