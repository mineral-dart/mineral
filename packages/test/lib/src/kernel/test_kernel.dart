import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/mineral_testing.dart';
import 'package:mineral/services.dart' show HttpClientContract;
// ignore: implementation_imports
import 'package:mineral/src/domains/common/kernel.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/common/pending_confirmations.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/common/runtime_state.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/events/event_listener.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/providers/provider_manager.dart';
// ignore: implementation_imports
import 'package:mineral/src/infrastructure/internals/marshaller/marshaller.dart';
// ignore: implementation_imports
import 'package:mineral/src/infrastructure/internals/packets/packet_listener.dart';

import '../data_store/seed_store.dart';
import '../data_store/test_data_store_facade.dart';
import '../fakes/fake_websocket_orchestrator.dart';
import '../recorders/bot_actions.dart';
import '../recorders/handler_error.dart';
import '../recorders/recording_http_client.dart';
import '../simulators/interaction_payloads.dart';
import 'packet_pipeline.dart';
import 'pending_tracker.dart';
import 'tracking_decorators.dart';

/// Boots the production Mineral object graph without WebSocket or HTTP.
///
/// [TestKernel] is the in-memory equivalent of `ClientBuilder.build()`: the
/// event listener, provider and global-state managers, component manager,
/// marshaller/datastore cluster, command manager, packet listener and
/// [Kernel] are the real implementations wired the way `composeApp` wires
/// them. Only the HTTP client ([RecordingHttpClient]) and the websocket
/// orchestrator are replaced by fakes.
///
/// Each kernel owns a fresh [IocContainer] and uses [scopedIoc] to swap it in
/// for the duration of the test. Call [dispose] in `tearDown` to restore the
/// previous global container and release resources.
final class TestKernel {
  final IocContainer container;
  final IocContainer Function() _restore;
  final Kernel _kernel;

  /// The fake logger backing this kernel.
  final FakeLogger logger;

  /// Recorder of every observable bot side-effect.
  final BotActions actions;

  /// Seeded data served by the recording HTTP client.
  final TestDataStoreFacade dataStore;

  /// Seeded and simulator-provided data behind [dataStore].
  final SeedStore seeds;

  /// Errors collected from command, event and component handlers.
  final List<HandlerError> errors;

  /// Real client registered on this kernel.
  final Client client;

  /// Entry point used to push raw gateway payloads through the packets.
  final PacketPipeline pipeline;

  bool _disposed = false;

  TestKernel._(
    this.container,
    this._restore,
    this._kernel,
    this.logger,
    this.actions,
    this.dataStore,
    this.seeds,
    this.errors,
    this.client,
    this.pipeline,
  );

  /// Creates a new kernel and installs it as the active [ioc] container.
  ///
  /// [intents] is the bitfield the bot is configured with.
  factory TestKernel.boot({int intents = Intent.all}) {
    final runtimeState = RuntimeState();
    final tracker = PendingTracker(
      () =>
          runtimeState.waits.count + runtimeState.confirmations.waiting.length,
    );
    final logger = FakeLogger();
    final actions = BotActions();
    final seeds = SeedStore(actions);
    final errors = <HandlerError>[];
    final httpClient = RecordingHttpClient(actions, tracker, seeds);
    final wss = FakeWebsocketOrchestrator(intents: intents);

    final realEventListener = EventListener();
    final eventListener = TrackingEventListener(realEventListener, tracker);
    final providerManager = ProviderManager(logger: logger);
    final globalState = GlobalStateManager();
    final interactiveComponent = TrackingComponentManager(
      InteractiveComponentManager(logger: logger),
      tracker,
    );

    final dataLayer = composeDataLayer(
      marshallerLogger: logger,
      dataStoreLogger: logger,
      httpLogger: logger,
      cache: null,
      httpClient: httpClient,
      wss: wss,
      runtimeState: runtimeState,
    );

    runtimeState.bot = Bot.fromJson(
      <String, dynamic>{
        'user': <String, dynamic>{
          'id': SimulationIds.applicationId,
          'username': 'mineral_test',
          'discriminator': '0',
          'mfa_enabled': false,
          'global_name': null,
          'flags': 0,
          'avatar': null,
        },
        'v': 10,
        'session_type': 'normal',
        'private_channels': <dynamic>[],
        'presences': <dynamic>[],
        'guilds': <dynamic>[],
        'application': <String, dynamic>{
          'id': SimulationIds.applicationId,
          'flags': 0,
        },
      },
      wss: wss,
      entityContext: dataLayer.entityContext,
    );

    final commandManager = CommandInteractionManager(
      dataStore: dataLayer.dataStore,
      marshaller: dataLayer.marshaller,
      ctx: dataLayer.entityContext,
    );
    commandManager.dispatcher = TrackingInteractionDispatcher(
      commandManager.dispatcher,
      tracker,
    );

    final packetListener = PacketListener(
      marshaller: dataLayer.marshaller,
      dataStore: dataLayer.dataStore,
      interactiveComponent: interactiveComponent,
      commandManager: commandManager,
      entityContext: dataLayer.entityContext,
      runtimeState: runtimeState,
      cacheConfig: CacheConfig.defaults(),
    );

    final kernel = Kernel(
      logger: logger,
      httpClient: httpClient,
      packetListener: packetListener,
      providerManager: providerManager,
      eventListener: eventListener,
      globalState: globalState,
      interactiveComponent: interactiveComponent,
      wss: wss,
      runtimeState: runtimeState,
    );

    packetListener
      ..kernel = kernel
      ..init();
    realEventListener.kernel = kernel;

    commandManager.onCommandError = (failure) => errors.add(
      HandlerError(
        error: failure.error,
        stackTrace: failure.stackTrace,
        commandName: failure.commandName,
      ),
    );
    eventListener.onEventError = (event, error, stackTrace) => errors.add(
      HandlerError(error: error, stackTrace: stackTrace, eventName: event.name),
    );
    interactiveComponent.onComponentError = (component, error, stackTrace) =>
        errors.add(
          HandlerError(
            error: error,
            stackTrace: stackTrace,
            customId: component.customId,
          ),
        );

    final container = IocContainer()
      ..bind<LoggerContract>(() => logger)
      ..bind<HttpClientContract>(() => httpClient)
      ..bind<Kernel>(() => kernel)
      ..bind<GlobalStateManager>(() => globalState)
      ..bind<MarshallerContract>(() => dataLayer.marshaller)
      ..bind<DataStoreContract>(() => dataLayer.dataStore)
      ..bind<CommandInteractionManagerContract>(() => commandManager)
      ..bind<WebsocketOrchestratorContract>(() => wss)
      ..bind<InteractiveComponentManagerContract>(() => interactiveComponent);

    final restore = scopedIoc(container);

    final client = Client(
      kernel,
      rest: dataLayer.dataStore,
      commandManager: commandManager,
    );

    return TestKernel._(
      container,
      restore,
      kernel,
      logger,
      actions,
      TestDataStoreFacade(seeds),
      seeds,
      errors,
      client,
      PacketPipeline(
        packetListener.dispatcher,
        tracker,
        logger,
        runtimeState.waits,
        intents,
      ),
    );
  }

  /// The confirmations handlers are waiting for.
  PendingConfirmations get confirmations => _kernel.runtimeState.confirmations;

  /// Completes when every handler is done, or waits for an answer.
  Future<void> settle() => pipeline.settle();

  /// Restores the previous global container and disposes bindings.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;

    try {
      await runWithIoc(container, _kernel.dispose);
    } finally {
      _restore();
    }
  }
}
