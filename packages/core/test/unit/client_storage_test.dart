import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

final class _Recorder extends TaskHandler {
  final List<ScheduledTask> tasks = [];

  @override
  String get name => 'unban';

  @override
  void handle(ScheduledTask task) => tasks.add(task);
}

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('client_storage_test');
    File('${root.path}/.env').writeAsStringSync(
      'TOKEN=token\n'
      'INTENT=0\n'
      'LOG_LEVEL=INFO\n'
      'DISCORD_REST_API_VERSION=10\n'
      'DISCORD_WS_VERSION=10\n',
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  ({Client client, AppComposition app}) compose(StorageContract storage) {
    final app = composeApp(
      env: Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false),
      logger: FakeLogger(),
      storage: storage,
    );
    return (
      client: Client(
        app.kernel,
        rest: app.dataStore,
        commandManager: app.appState.commandManager,
      ),
      app: app,
    );
  }

  test('a task scheduled before a restart runs after it', () async {
    final path = '${root.path}/bot.json';

    final first = FileStorage(path);
    await first.init();
    final before = compose(first).client..register<_Recorder>(_Recorder.new);
    await before.scheduler.after(
      const Duration(milliseconds: 1),
      'unban',
      data: {'user': '42'},
    );
    await before.scheduler.dispose();
    await first.dispose();

    final second = FileStorage(path);
    await second.init();
    final recorder = _Recorder();
    final after = compose(second).client..register<_Recorder>(() => recorder);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await after.scheduler.start();
    await after.scheduler.dispose();

    expect(recorder.tasks.single.data, {'user': '42'});
    expect(await second.readAll(''), isEmpty);
  });

  group('guildStore with eraseOnLeave', () {
    Future<Map<String, dynamic>> valueAfterLeaving(
      Map<String, dynamic> payload,
    ) async {
      final (:client, :app) = compose(MemoryStorage());
      final store = client.guildStore<Map<String, dynamic>>(
        name: 'settings',
        decode: (json) => json,
        encode: (value) => value,
        defaults: () => {},
        eraseOnLeave: true,
      );
      await store.set(Snowflake('222'), {'lang': 'fr'});

      app.packetListener.dispatcher.dispatch(
        ShardMessage(
          type: 'GUILD_DELETE',
          opCode: OpCode.dispatch,
          sequence: 1,
          payload: payload,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));

      return store.get(Snowflake('222'));
    }

    test('deletes the settings when the bot leaves the guild', () async {
      expect(await valueAfterLeaving({'id': '222'}), isEmpty);
    });

    test('keeps them when the guild is only unavailable', () async {
      expect(await valueAfterLeaving({'id': '222', 'unavailable': true}), {
        'lang': 'fr',
      });
    });
  });
}
