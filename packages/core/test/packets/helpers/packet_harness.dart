import 'dart:async';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_logger.dart';
import '../../helpers/fake_websocket_orchestrator.dart';

final class PacketHarness {
  final PacketListener packets;
  final Kernel kernel;
  final MarshallerContract marshaller;
  final DataStoreContract dataStore;
  final FakeHttpClient http;
  final FakeLogger logger;
  final CommandInteractionManagerContract commands;
  final InteractiveComponentManagerContract components;

  PacketHarness._(
    this.packets,
    this.kernel,
    this.marshaller,
    this.dataStore,
    this.http,
    this.logger,
    this.commands,
    this.components,
  );

  factory PacketHarness({CacheProviderContract? cache, FakeHttpClient? http}) {
    final root = Directory.systemTemp.createTempSync('unlistened');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/.env').writeAsStringSync(
      'DART_ENV=development\n'
      'TOKEN=unit-test-token\n'
      'DISCORD_REST_API_VERSION=10\n'
      'DISCORD_WS_VERSION=10\n'
      'INTENT=53608447\n'
      'LOG_LEVEL=INFO\n',
    );
    final logger = FakeLogger();
    final app = composeApp(
      env: Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false),
      logger: logger,
    );
    final client = http ?? FakeHttpClient();
    final data = composeDataLayer(
      marshallerLogger: logger,
      dataStoreLogger: logger,
      httpLogger: logger,
      cache: cache,
      httpClient: client,
      wss: FakeWebsocketOrchestrator(),
      runtimeState: app.kernel.runtimeState,
    );
    final commands = CommandInteractionManager(
      dataStore: data.dataStore,
      marshaller: data.marshaller,
      ctx: data.entityContext,
    );
    final packets =
        PacketListener(
            marshaller: data.marshaller,
            dataStore: data.dataStore,
            interactiveComponent: app.appState.interactiveComponent,
            commandManager: commands,
            entityContext: data.entityContext,
            runtimeState: app.kernel.runtimeState,
          )
          ..kernel = app.kernel
          ..init();
    addTearDown(packets.dispose);
    return PacketHarness._(
      packets,
      app.kernel,
      data.marshaller,
      data.dataStore,
      client,
      logger,
      commands,
      app.appState.interactiveComponent,
    );
  }

  StreamSubscription<dynamic> on(Event event, [Function? handle]) => kernel
      .eventListener
      .listen(event: event, handle: handle ?? (Object _) {}, customId: null);

  Future<void> send(
    PacketType type, [
    Map<String, dynamic> payload = const {},
  ]) async {
    packets.dispatcher.dispatch(
      ShardMessage<Map<String, dynamic>>(
        type: type.name,
        opCode: OpCode.dispatch,
        sequence: 1,
        payload: payload,
      ),
    );
    await pumpEventQueue();
  }
}
