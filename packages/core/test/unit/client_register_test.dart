import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/utils/listenable.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

final class _Unknown implements Listenable {}

void main() {
  test('register names the type it cannot handle', () {
    final root = Directory.systemTemp.createTempSync('client_register_test');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/.env').writeAsStringSync(
      'TOKEN=token\n'
      'INTENT=0\n'
      'LOG_LEVEL=INFO\n'
      'DISCORD_REST_API_VERSION=10\n'
      'DISCORD_WS_VERSION=10\n',
    );
    final app = composeApp(
      env: Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false),
      logger: FakeLogger(),
    );
    final client = Client(
      app.kernel,
      rest: app.dataStore,
      commandManager: app.appState.commandManager,
    );

    expect(
      () => client.register<_Unknown>(_Unknown.new),
      throwsA(
        isA<ArgumentError>().having(
          (e) => '${e.message}',
          'message',
          contains('_Unknown cannot be registered'),
        ),
      ),
    );
  });
}
