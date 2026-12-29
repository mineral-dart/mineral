import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/kernel.dart';

import '../../helpers/fake_logger.dart';
import '../../helpers/fake_websocket_orchestrator.dart';

final class _Printer extends Provider {
  @override
  Future<void> dispose() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    stdout.writeln('disposed');
    await stdout.flush();
  }
}

/// A client that opens no connection to Discord.
Client offlineClient(Directory root, {Provider? provider}) {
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
  );
}

Future<void> main(List<String> args) async {
  final run = offlineClient(Directory(args.single), provider: _Printer()).run();
  await Future<void>.delayed(const Duration(milliseconds: 200));
  stdout.writeln('running');
  await run;
  stdout.writeln('stopped');
}
