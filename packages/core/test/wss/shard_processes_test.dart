import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/infrastructure/internals/wss/encoding_strategies/json_encoder.dart';
import 'package:mineral/src/infrastructure/internals/wss/local_identify_limiter.dart';
import 'package:mineral/src/infrastructure/internals/wss/sharding_config.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_orchestrator.dart';
import 'package:mineral/src/infrastructure/services/storage/memory_storage.dart';
import 'package:test/test.dart';

import '../helpers/fake_gateway.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/mocks.dart';

const _window = Duration(milliseconds: 400);
const _application = '100000000000000001';

/// The shard 1 of 4 serves this guild.
final _guildOfShard1 = '${1 << 22}';

final class _FailingLimiter implements IdentifyLimiterContract {
  int acquired = 0;
  bool isDisposed = false;

  @override
  Future<void> init() async {}

  @override
  Future<void> acquire(int key) async {
    if (++acquired > 1) {
      throw const SocketException('redis is down');
    }
  }

  @override
  Future<void> dispose() async => isDisposed = true;
}

final class _Command implements CommandDeclaration {
  _Command(this.name, this.context);

  final String name;
  final CommandContextType context;

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName(name)
    ..setDescription('Replies')
    ..setContext(context)
    ..setHandle((CommandContext ctx, CommandOptions options) {});
}

void main() {
  late FakeGateway gateway;
  late FakeLogger logger;
  late List<WebsocketOrchestrator> processes;

  setUp(() async {
    gateway = await FakeGateway.start();
    logger = FakeLogger();
    processes = [];
  });

  tearDown(() async {
    for (final process in processes) {
      await process.close();
      for (final shard in process.shards.values) {
        await shard.client.disconnect();
      }
    }
    await gateway.stop();
  });

  WebsocketOrchestrator process(
    List<int>? ids, {
    IdentifyLimiterContract? limiter,
    int maxConcurrency = 1,
    int recommended = 1,
  }) {
    final process = WebsocketOrchestrator(
      ShardingConfig(
        token: 'token',
        intent: 0,
        version: 10,
        encoding: JsonEncoderStrategy(logger: logger),
        maxReconnectDelay: Duration.zero,
      ),
      logger: logger,
      plan: ids == null ? null : ShardPlan(total: 4, ids: ids),
      identifyLimiter: limiter ?? LocalIdentifyLimiter(window: Duration.zero),
      httpClient: FakeHttpClient(
        const [],
        (_) => <String, dynamic>{
          'url': gateway.url,
          'shards': recommended,
          'session_start_limit': {
            'remaining': 1000,
            'reset_after': 0,
            'max_concurrency': maxConcurrency,
          },
        },
      ),
    );
    processes.add(process);
    return process;
  }

  Future<void> until(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Timed out. Frames: ${gateway.frames}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  List<Duration> gaps(Iterable<int> shards) {
    final times = [for (final shard in shards) ...?gateway.identifies[shard]]
      ..sort();
    return [for (var i = 1; i < times.length; i++) times[i] - times[i - 1]];
  }

  group('the shards of a process', () {
    test('are the ones it was given', () async {
      final wss = process([3, 1, 3]);

      await wss.createShards(FakeRunningStrategy());
      await until(() => gateway.frames.length == 2);

      expect(wss.shards.keys, [1, 3]);
      expect(gateway.frames.map((frame) => (frame.data as Map)['shard']), [
        [1, 4],
        [3, 4],
      ]);
    });

    test('are all of them by default', () async {
      final wss = process(null, recommended: 3);

      await wss.createShards(FakeRunningStrategy());

      expect(wss.shards.keys, [0, 1, 2]);
      expect(wss.shards.values.map((shard) => shard.shardCount), [3, 3, 3]);
    });

    test('cannot be empty, negative or above the total', () {
      for (final (total, ids) in [
        (4, <int>[]),
        (4, [-1]),
        (4, [0, 4]),
        (0, [0]),
      ]) {
        expect(
          () => ClientBuilder().setShards(total: total, ids: ids),
          throwsArgumentError,
        );
      }
    });

    test('cannot be set for a bot without a gateway', () {
      expect(
        () => ClientBuilder()
            .setShards(total: 2, ids: [0])
            .receiveInteractionsOverHttp()
            .build(),
        throwsStateError,
      );
    });
  });

  group('the identify limit', () {
    test('holds across processes, for the shards of one key', () async {
      final limiter = LocalIdentifyLimiter(window: _window);

      await [
        process([0, 1], limiter: limiter, maxConcurrency: 2),
        process([2, 3], limiter: limiter, maxConcurrency: 2),
      ].map((wss) => wss.createShards(FakeRunningStrategy())).wait;
      await until(() => gateway.identifies.length == 4);

      expect(gaps([0, 2]).single, greaterThan(_window * 0.75));
      expect(gaps([1, 3]).single, greaterThan(_window * 0.75));
      expect(gaps([0, 1]).single, lessThan(_window * 0.75));
    });

    test('holds after invalid sessions', () async {
      final limiter = LocalIdentifyLimiter(window: _window);
      await [
        process([0], limiter: limiter),
        process([1], limiter: limiter),
      ].map((wss) => wss.createShards(FakeRunningStrategy())).wait;
      await until(() => gateway.identifies.length == 2);

      for (final connection in gateway.connections.toList()) {
        connection.send(OpCode.invalidSession.value, data: false);
      }
      await until(() => gateway.frames.length == 4);

      expect(gaps([0, 1]), everyElement(greaterThan(_window * 0.75)));
    });

    test('does not delay a resumed session', () async {
      final limiter = _FailingLimiter();
      final wss = process([1], limiter: limiter);
      await wss.createShards(FakeRunningStrategy());
      await until(() => wss.shards[1]!.authentication.sessionId != null);

      gateway.connections.single.drop();
      await until(() => gateway.frames.length == 2);

      expect(gateway.frames.last.op, OpCode.resume.value);
      expect(limiter.acquired, 1);
    });

    test('keeps no shard offline when the limiter fails', () async {
      final limiter = _FailingLimiter();
      final wss = process([1], limiter: limiter);
      await wss.createShards(FakeRunningStrategy());
      await until(() => gateway.frames.length == 1);

      gateway.connections.single.send(OpCode.invalidSession.value, data: false);
      await until(() => gateway.frames.length == 2);

      expect(gateway.frames.last.op, OpCode.identify.value);
      expect(logger.warnings.join(), contains('redis is down'));
      await wss.close();
      expect(limiter.isDisposed, isTrue);
    });

    test('opens no shard once the process stops', () async {
      final wss = process([
        0,
        1,
      ], limiter: LocalIdentifyLimiter(window: _window));

      final starting = wss.createShards(FakeRunningStrategy());
      await until(() => gateway.identifies.length == 1);
      await wss.close();
      await starting;

      expect(wss.shards.keys, [0]);
    });
  });

  test('a request for a guild of another process names its shard', () async {
    final wss = process([0, 2]);
    await wss.createShards(FakeRunningStrategy());
    final matcher = throwsA(
      isA<StateError>().having(
        (e) => e.message,
        'message',
        contains('shard 1'),
      ),
    );

    await expectLater(wss.getMemberPresence(_guildOfShard1, '1'), matcher);
    expect(() => wss.requestChannelInfo(_guildOfShard1), matcher);
    expect(wss.requestQueue, isEmpty);
  });

  test('two processes make one bot', () async {
    final root = Directory.systemTemp.createTempSync('shard_processes');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/.env').writeAsStringSync('TOKEN=token\nINTENT=1\n');
    gateway.readyData = {
      'v': 10,
      'user': {
        'id': _application,
        'username': 'bot',
        'discriminator': '0',
        'mfa_enabled': false,
        'global_name': null,
        'flags': 0,
        'avatar': null,
      },
      'session_type': 'normal',
      'private_channels': <dynamic>[],
      'presences': <dynamic>[],
      'guilds': <dynamic>[],
      'application': {'id': _application, 'flags': 0},
    };

    final storage = MemoryStorage();
    final limiter = LocalIdentifyLimiter(window: Duration.zero);
    final registrations = <int, List<String>>{0: [], 1: []};
    final ready = <int>[];
    final tasks = <(int, String)>[];
    final clients = <Client>[];

    for (final shard in [0, 1]) {
      final app = http.runWithClient(
        () => composeApp(
          env: Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false),
          logger: logger,
          storage: storage,
          shardPlan: ShardPlan(total: 2, ids: [shard]),
          identifyLimiter: limiter,
        ),
        () => MockClient((request) async {
          final path = request.url.path;
          if (request.method == 'PUT') {
            registrations[shard]!.add(path);
          }
          return http.Response(
            jsonEncode(
              path.endsWith('/gateway/bot')
                  ? {'url': gateway.url, 'shards': 1}
                  : <String, dynamic>{},
            ),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      final client = Client(
        app.kernel,
        rest: app.dataStore,
        commandManager: app.appState.commandManager,
      );
      clients.add(client);
      client
        ..register<_Command>(() => _Command('ping', CommandContextType.global))
        ..events.ready((_) => ready.add(shard))
        ..scheduler.handle('unban', (task) => tasks.add((shard, task.id)));
      await client.init();
    }

    await until(() => ready.length == 2);
    await clients.first.scheduler.at(DateTime.now(), 'unban', id: 'a');
    await clients.last.scheduler.at(DateTime.now(), 'unban', id: 'b');
    await until(() => tasks.length == 2);
    for (final client in clients) {
      await client.dispose();
    }

    expect(registrations, {
      0: ['/api/v10/applications/$_application/commands'],
      1: isEmpty,
    });
    expect(tasks, unorderedEquals([(0, 'a'), (1, 'b')]));
  });
}
