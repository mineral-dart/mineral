import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mineral/api.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_endpoint.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_logger.dart';

const _application = '100000000000000001';
const _guild = '200000000000000001';
const _user = '300000000000000001';

String _hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

final class _Reply implements CommandDeclaration {
  _Reply(this.name, this.context);

  final String name;
  final CommandContextType context;

  Future<void> handle(CommandContext ctx, CommandOptions options) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('pong'));
    await ctx.interaction.editReply(builder: MessageBuilder.text('edited'));
  }

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName(name)
    ..setDescription('Replies')
    ..setContext(context)
    ..setHandle(handle);
}

void main() {
  final ed25519 = Ed25519();
  late KeyPair keys;
  late Directory root;
  late List<http.Request> toDiscord;
  late Object Function(http.Request request) discord;
  late AppComposition app;
  late Client client;
  late FakeLogger logger;

  setUp(() async {
    keys = await ed25519.newKeyPair();
    final publicKey = await keys.extractPublicKey() as SimplePublicKey;
    root = Directory.systemTemp.createTempSync('interaction_endpoint');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/.env').writeAsStringSync('TOKEN=token\n');

    toDiscord = [];
    discord = (request) => switch (request.url.path) {
      '/api/v10/users/@me' => {
        'id': _application,
        'username': 'bot',
        'discriminator': '0',
        'global_name': null,
        'avatar': null,
      },
      '/api/v10/applications/@me' => {
        'id': _application,
        'verify_key': _hex(publicKey.bytes),
      },
      '/api/v10/users/@me/guilds' => [
        {'id': _guild, 'name': 'Mineral'},
      ],
      '/api/v10/channels/500000000000000001' => {
        'id': '500000000000000001',
        'type': 1,
        'recipients': <dynamic>[],
      },
      _ => <String, dynamic>{},
    };

    logger = FakeLogger();
    app = http.runWithClient(
      () => composeApp(
        env: Env()
          ..defineOf(
            () => AppEnv(intent: false),
            root: root,
            includeDartEnv: false,
          ),
        logger: logger,
        interactionAddress: (host: InternetAddress.loopbackIPv4, port: 0),
      ),
      () => MockClient((request) async {
        toDiscord.add(request);
        final answer = discord(request);
        return http.Response(
          answer is int ? '{}' : jsonEncode(answer),
          answer is int ? answer : 200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    client = Client(
      app.kernel,
      rest: app.dataStore,
      commandManager: app.appState.commandManager,
    );
    addTearDown(client.dispose);
  });

  int port() => (app.wss as InteractionEndpoint).port;

  Future<(int, String)> send(
    List<int> body, {
    Map<String, String> headers = const {},
    String method = 'POST',
  }) async {
    final connection = HttpClient();
    try {
      final request = await connection.open(method, '127.0.0.1', port(), '/');
      headers.forEach(request.headers.set);
      request.add(body);
      final response = await request.close();
      return (response.statusCode, await utf8.decodeStream(response));
    } finally {
      connection.close(force: true);
    }
  }

  Future<(int, String)> sendSigned(
    Object? payload, {
    KeyPair? by,
    List<int>? sent,
  }) async {
    const timestamp = '1767000000';
    final body = utf8.encode(payload is String ? payload : jsonEncode(payload));
    final signature = await ed25519.sign([
      ...utf8.encode(timestamp),
      ...body,
    ], keyPair: by ?? keys);
    final answer = await send(
      sent ?? body,
      headers: {
        'X-Signature-Ed25519': _hex(signature.bytes),
        'X-Signature-Timestamp': timestamp,
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return answer;
  }

  Map<String, dynamic> command(String name) => {
    'id': '400000000000000001',
    'application_id': _application,
    'type': 2,
    'token': 'interaction-token',
    'version': 1,
    'context': 1,
    'channel_id': '500000000000000001',
    'user': {
      'id': _user,
      'username': 'user',
      'discriminator': '0',
      'global_name': null,
      'avatar': null,
      'public_flags': 0,
    },
    'data': {'id': '600000000000000001', 'name': name, 'type': 1},
  };

  Iterable<http.Request> sentTo(String path) =>
      toDiscord.where((request) => request.url.path == '/api/v10$path');

  test('a signed command reaches its handler, which replies', () async {
    client.register<_Reply>(() => _Reply('ping', CommandContextType.global));
    await client.init();

    expect(await sendSigned(command('ping')), (202, ''));
    expect(logger.errors, isEmpty);

    final callback = sentTo(
      '/interactions/400000000000000001/interaction-token/callback',
    ).single;
    expect(callback.body, contains('pong'));
    expect(
      sentTo('/webhooks/$_application/interaction-token/messages/@original'),
      hasLength(1),
    );
  });

  test('a PING gets a PONG', () async {
    await client.init();

    expect(await sendSigned({'type': 1}), (200, '{"type":1}'));
  });

  test('a request that Discord did not sign reaches no handler', () async {
    client.register<_Reply>(() => _Reply('ping', CommandContextType.global));
    await client.init();
    final body = utf8.encode(jsonEncode(command('ping')));

    expect((await send(body)).$1, 401);
    expect(
      (await sendSigned(command('ping'), by: await ed25519.newKeyPair())).$1,
      401,
    );
    expect(
      (await sendSigned(command('other'), sent: body)).$1,
      401,
      reason: 'the body is not the signed one',
    );
    expect(toDiscord.where((r) => r.url.path.contains('callback')), isEmpty);
  });

  test('refuses what is not an interaction', () async {
    await client.init();

    expect((await send([], method: 'GET')).$1, 405);
    expect((await sendSigned('not json')).$1, 400);
    expect((await sendSigned([1])).$1, 400);
  });

  test('registers the commands and opens no gateway', () async {
    Bot? ready;
    client
      ..register<_Reply>(() => _Reply('ping', CommandContextType.global))
      ..register<_Reply>(() => _Reply('ban', CommandContextType.guild))
      ..events.ready((bot) => ready = bot);
    await client.init();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(
      sentTo('/applications/$_application/commands').single.body,
      contains('ping'),
    );
    expect(
      sentTo('/applications/$_application/guilds/$_guild/commands').single.body,
      contains('ban'),
    );
    expect(ready!.id, Snowflake(_application));
    expect(ready!.guildIds, [_guild]);
    expect(sentTo('/gateway/bot'), isEmpty);
  });

  test('reads every page of the guilds', () async {
    final first = discord;
    discord = (request) {
      if (request.url.path != '/api/v10/users/@me/guilds') {
        return first(request);
      }
      return request.url.queryParameters['after'] == '199'
          ? [
              {'id': '200'},
            ]
          : [
              for (var i = 0; i < 200; i++) {'id': '$i'},
            ];
    };
    Bot? ready;
    client.events.ready((bot) => ready = bot);
    await client.init();
    await Future<void>.delayed(Duration.zero);

    expect(ready!.guildIds, hasLength(201));
  });

  test('an invalid token fails the startup', () async {
    discord = (_) => 401;

    await expectLater(client.init(), throwsA(isA<TokenException>()));
  });

  test('is ready once open, and disposing closes the port', () async {
    expect(client.health.isReady, isFalse);
    await client.init();
    expect(client.health.isReady, isTrue);

    final used = port();
    await client.dispose();
    await expectLater(
      Socket.connect('127.0.0.1', used),
      throwsA(isA<SocketException>()),
    );
  });

  test('opens no port when it is closed during the start', () async {
    final endpoint = app.wss as InteractionEndpoint;
    final first = discord;
    discord = (request) {
      unawaited(endpoint.close());
      return first(request);
    };
    await client.init();

    expect(() => endpoint.port, throwsA(isA<TypeError>()));
  });

  test('what needs the gateway says so', () async {
    Bot? ready;
    client.events.ready((bot) => ready = bot);
    await client.init();
    await Future<void>.delayed(Duration.zero);

    expect(
      () => ready!.setPresence(status: StatusType.idle),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', contains('HTTP')),
      ),
    );
  });

  test('build refuses a cache', () {
    expect(
      () => ClientBuilder()
          .setCache((_) => FakeCacheProvider())
          .receiveInteractionsOverHttp()
          .build(),
      throwsStateError,
    );
  });
}
