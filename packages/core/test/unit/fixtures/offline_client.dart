import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/kernel.dart';

import '../../helpers/fake_logger.dart';
import '../../helpers/fake_websocket_orchestrator.dart';

final class _Printer extends Provider {
  _Printer(this.flags);

  final Set<String> flags;

  @override
  Future<void> ready() async {
    stdout.writeln('initializing');
    await stdout.flush();
    if (flags.contains('slow')) {
      await Future<void>.delayed(const Duration(seconds: 3));
    }
    if (flags.contains('failing')) {
      throw StateError('init failed');
    }
  }

  @override
  Future<void> dispose() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    stdout.writeln('disposed');
    await stdout.flush();
  }
}

/// A client that opens no connection to Discord.
Client offlineClient(
  Directory root, {
  Provider? provider,
  CacheProviderContract? cache,
}) {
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
  if (provider != null) {
    app.kernel.providerManager.register(provider);
  }
  final kernel = Kernel(
    logger: app.kernel.logger,
    httpClient: app.kernel.httpClient,
    packetListener: app.kernel.packetListener,
    eventListener: app.kernel.eventListener,
    providerManager: app.kernel.providerManager,
    globalState: app.kernel.globalState,
    interactiveComponent: app.kernel.interactiveComponent,
    runtimeState: app.kernel.runtimeState,
    wss: FakeWebsocketOrchestrator(),
  );
  return Client(
    kernel,
    rest: app.dataStore,
    commandManager: app.appState.commandManager,
    cache: cache,
  );
}

Future<void> main(List<String> args) async {
  final flags = args.skip(1).toSet();
  final client = offlineClient(
    Directory(args.first),
    provider: _Printer(flags),
  );
  final run = client.run()..ignore();
  await Future<void>.delayed(const Duration(milliseconds: 200));
  stdout.writeln('running');
  for (final flag in flags.where((flag) => flag.startsWith('exit='))) {
    exitCode = int.parse(flag.substring(5));
  }
  if (flags.contains('fatal')) {
    client.wss.onFatalError?.call(FatalGatewayException('Invalid token', 4004));
    await client.dispose();
  }
  try {
    await run;
  } on Object {
    stdout.writeln('failed');
    return;
  }
  stdout.writeln('stopped');
}
