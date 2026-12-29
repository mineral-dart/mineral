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

        expect(output, ['running', 'disposed', 'stopped']);
        expect(exitCode, 0);
      },
      testOn: '!windows',
      timeout: const Timeout(Duration(minutes: 1)),
    );
  }

  test('run completes when the client is disposed by other means', () async {
    final client = offlineClient(root);

    final run = client.run();
    await client.dispose();

    await expectLater(run, completes);
  });
}
