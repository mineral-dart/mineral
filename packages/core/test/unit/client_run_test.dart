import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'fixtures/offline_client.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('client_run_test'));

  tearDown(() => root.deleteSync(recursive: true));

  for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    test(
      '$signal disposes the client and ends the process',
      () async {
        final bot = await Process.start(Platform.resolvedExecutable, [
          'test/unit/fixtures/offline_client.dart',
          root.path,
        ]);
        addTearDown(() => bot.kill(ProcessSignal.sigkill));
        final output = <String>[];
        final done = bot.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((line) {
              output.add(line);
              if (line == 'running') {
                bot.kill(signal);
              }
            })
            .asFuture<void>();

        final exitCode = await bot.exitCode;
        await done;

        expect(output, ['initializing', 'running', 'disposed', 'stopped']);
        expect(exitCode, 0);
      },
      testOn: '!windows',
      timeout: const Timeout(Duration(minutes: 1)),
    );
  }

  for (final (already, expected) in [(0, 1), (3, 3)]) {
    test('a fatal gateway error ends the process with $expected '
        'when the code was $already', () async {
      final result = await Process.run(Platform.resolvedExecutable, [
        'test/unit/fixtures/offline_client.dart',
        root.path,
        'exit=$already',
        'fatal',
      ]);

      expect((result.stdout as String).trim().split('\n'), [
        'initializing',
        'running',
        'disposed',
        'stopped',
      ]);
      expect(result.exitCode, expected);
    }, timeout: const Timeout(Duration(minutes: 1)));
  }

  test(
    'a signal during the start disposes the client and ends run',
    () async {
      final bot = await Process.start(Platform.resolvedExecutable, [
        'test/unit/fixtures/offline_client.dart',
        root.path,
        'slow',
      ]);
      addTearDown(() => bot.kill(ProcessSignal.sigkill));
      final output = <String>[];
      final watch = Stopwatch();
      final done = bot.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            output.add(line);
            if (line == 'initializing') {
              watch.start();
              bot.kill(ProcessSignal.sigint);
            }
            if (line == 'stopped') {
              watch.stop();
            }
          })
          .asFuture<void>();

      final exitCode = await bot.exitCode;
      await done;

      expect(output, ['initializing', 'disposed', 'running', 'stopped']);
      expect(exitCode, 0);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    },
    testOn: '!windows',
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test(
    'run rethrows a failing start and leaves the process free to end',
    () async {
      final result = await Process.run(Platform.resolvedExecutable, [
        'test/unit/fixtures/offline_client.dart',
        root.path,
        'failing',
      ]).timeout(const Duration(seconds: 30));

      expect((result.stdout as String).trim().split('\n'), [
        'initializing',
        'running',
        'failed',
      ]);
      expect(result.exitCode, 0);
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test('run completes when the client is disposed by other means', () async {
    final client = offlineClient(root);

    final run = client.run();
    await client.dispose();

    await expectLater(run, completes);
  });
}
