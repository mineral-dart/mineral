import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/client/mineral_version.dart';
import 'package:mineral/src/domains/common/app_state.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/domains/container/ioc_container.dart';
import 'package:mineral/src/domains/events/event_listener.dart';
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
import 'package:mineral/src/domains/providers/provider_manager.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_endpoint.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_listener.dart';
import 'package:mineral/src/infrastructure/internals/wss/sharding_config.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_orchestrator.dart';

/// Composition output of [composeApp]: the application graph every
/// downstream bot is built from. Mirrors the shape of [DataLayerComposition]
/// in `marshaller.dart` — the fields most callers need direct access to are
/// exposed individually even though most are also reachable through
/// [appState], because [composeApp] is the only sanctioned place where the
/// graph's two genuine construction cycles are closed:
/// [WebsocketOrchestrator.onFatalDisconnect] <-> [Kernel], and
/// [PacketListener.kernel] / [PacketListener.init] <-> [Kernel]. Outside this
/// function the graph appears fully wired and immutable.
typedef AppComposition = ({
  Kernel kernel,
  PacketListener packetListener,
  WebsocketOrchestratorContract wss,
  DataStoreContract dataStore,
  MarshallerContract marshaller,
  AppState appState,
});

/// Builds the full application graph — every module [ClientBuilder.build]
/// constructs, wired together — from an explicitly-passed [env] instead of
/// the process-global one. This is what makes the composition root testable:
/// a test can call [composeApp] directly with an [Env] it controls and
/// inspect the returned graph, without touching process globals.
///
/// [composeApp] never reads or writes the global `ioc` container; mirroring
/// bindings into it for end-user DX is [ClientBuilder.build]'s job, once it
/// has a finished [AppComposition] in hand.
AppComposition composeApp({
  required Env env,
  LoggerContract? logger,
  CacheProviderContract? cache,
  StorageContract? storage,
  CacheConfig? cacheConfig,
  String? token,
  int? intent,
  int? discordRestHttpVersion,
  int? discordWssVersion,
  WebsocketEncoder wssEncoder = WebsocketEncoder.json,
  AllowedMentions? allowedMentions,
  InteractionAddress? interactionAddress,
  ShardPlan? shardPlan,
  IdentifyLimiterContract? identifyLimiter,
  int? maxReconnectAttempts,
  Duration maxReconnectDelay = const Duration(seconds: 60),
}) {
  final resolvedCacheConfig = cacheConfig ?? CacheConfig.defaults();

  final logLevel = env.get(AppEnv.logLevel);
  final dartEnv = env.get<DartEnv>(AppEnv.dartEnv);

  final resolvedLogger = logger ?? Logger(logLevel as LogLevel, dartEnv.value);

  // Dedicated subsystem loggers so output is prefixed with a meaningful
  // label (`[websocket]`, `[http]`, `[datastore]`, `[marshaller]`) instead
  // of the default `[mineral]`. Only applies when the caller hasn't
  // overridden the logger — custom loggers are used as-is to respect their
  // own labelling conventions.
  LoggerContract labelled(String label) =>
      logger ?? Logger(logLevel as LogLevel, dartEnv.value, label: label);

  final wssLogger = labelled('websocket');
  final httpLogger = labelled('http');
  final dataStoreLogger = labelled('datastore');
  final marshallerLogger = labelled('marshaller');

  final resolvedToken = token ?? env.get<String>(AppEnv.token);
  final resolvedIntent = interactionAddress != null
      ? 0
      : intent ?? env.get<int>(AppEnv.intent);

  final httpVersion =
      discordRestHttpVersion ?? env.get<int>(AppEnv.discordRestHttpVersion);

  final shardVersion =
      discordWssVersion ?? env.get<int>(AppEnv.discordWssVersion);

  final wsEncodingStrategy = env.get(
    AppEnv.discordWssEncoding,
    defaultValue: wssEncoder,
  );

  final httpClient = HttpClient(
    config: HttpClientConfigImpl(
      uri: Uri.parse('https://discord.com/api/v$httpVersion'),
      headers: {
        Header.userAgent(
          'DiscordBot (https://mineral-dart.dev, $mineralVersion)',
        ),
        Header.contentType('application/json'),
      },
    ),
  );
  final http = ResilientHttpClient(httpClient);

  final shardConfig = ShardingConfig(
    token: resolvedToken,
    intent: resolvedIntent,
    version: shardVersion,
    encoding: wsEncodingStrategy.strategy(logger: wssLogger),
    maxReconnectAttempts: maxReconnectAttempts,
    maxReconnectDelay: maxReconnectDelay,
  );

  final eventListener = EventListener();
  final providerManager = ProviderManager(logger: resolvedLogger);
  final globalStateManager = GlobalStateManager();
  final interactiveComponent = InteractiveComponentManager(
    logger: labelled('components'),
  );
  final endpoint = interactionAddress == null
      ? null
      : InteractionEndpoint(
          shardConfig,
          address: interactionAddress,
          httpClient: http,
          logger: labelled('interactions'),
        );
  final gateway = endpoint == null
      ? WebsocketOrchestrator(
          shardConfig,
          logger: wssLogger,
          httpClient: http,
          plan: shardPlan,
          identifyLimiter: identifyLimiter,
        )
      : null;
  final WebsocketOrchestratorContract wssOrchestrator = endpoint ?? gateway!;

  final runtimeState = RuntimeState();

  final dataLayer = composeDataLayer(
    marshallerLogger: marshallerLogger,
    dataStoreLogger: dataStoreLogger,
    httpLogger: httpLogger,
    cache: cache,
    httpClient: http,
    wss: wssOrchestrator,
    runtimeState: runtimeState,
    allowedMentions: allowedMentions,
  );
  final marshaller = dataLayer.marshaller;
  final dataStore = dataLayer.dataStore;
  final entityContext = dataLayer.entityContext;
  final commandManager = CommandInteractionManager(
    dataStore: dataStore,
    marshaller: marshaller,
    ctx: entityContext,
  );

  // PacketListener is constructed here — after all its dependencies are
  // available but before Kernel, because Kernel takes PacketListener as a
  // required argument. The only field that cannot be passed here is `kernel`
  // itself (genuine cycle), which is wired via the setter below.
  final packetListener = PacketListener(
    marshaller: marshaller,
    dataStore: dataStore,
    interactiveComponent: interactiveComponent,
    commandManager: commandManager,
    entityContext: entityContext,
    runtimeState: runtimeState,
    cacheConfig: resolvedCacheConfig,
    registersGlobalCommands: shardPlan?.isPrimary ?? true,
  );

  final kernel = Kernel(
    logger: resolvedLogger,
    httpClient: http,
    packetListener: packetListener,
    providerManager: providerManager,
    eventListener: eventListener,
    globalState: globalStateManager,
    interactiveComponent: interactiveComponent,
    wss: wssOrchestrator,
    runtimeState: runtimeState,
    cache: cache,
    storage: storage,
    shardPlan: shardPlan,
    onDisposing: endpoint?.close ?? gateway?.close,
    onDisposed: httpClient.close,
  );

  // Close the cycle: the orchestrator was built before the kernel, so its
  // fatal-disconnect hook is wired here once the kernel exists.
  gateway?.onFatalDisconnect = kernel.dispose;
  endpoint?.registerGuildCommands = (applicationId, guildId) async {
    try {
      await commandManager.registerGuild(applicationId, guildId);
    } on Exception catch (e) {
      resolvedLogger.error(
        'Command registration failed for guild $guildId: $e',
      );
    }
  };

  final appState = AppState(
    logger: resolvedLogger,
    httpClient: http,
    cache: cache,
    cacheConfig: resolvedCacheConfig,
    marshaller: marshaller,
    dataStore: dataStore,
    wss: wssOrchestrator,
    packetListener: packetListener,
    eventListener: eventListener,
    providerManager: providerManager,
    globalState: globalStateManager,
    interactiveComponent: interactiveComponent,
    commandManager: commandManager,
    kernel: kernel,
  );

  // Wire the one field that could not be passed at construction time (cycle).
  packetListener
    ..kernel = appState.kernel
    ..init();

  eventListener.kernel = appState.kernel;

  return (
    kernel: kernel,
    packetListener: packetListener,
    wss: wssOrchestrator,
    dataStore: dataStore,
    marshaller: marshaller,
    appState: appState,
  );
}

final class ClientBuilder {
  LoggerContract? _logger;
  CacheProviderContract? _cache;
  StorageContract? _storage;
  CacheConfig _cacheConfig = CacheConfig.defaults();
  final List<DefineEnvironment Function()> _definitions = [];
  final List<ConstructableWithArgs<ProviderContract, Client>> _providers = [];

  WebsocketEncoder _wssEncoder = WebsocketEncoder.json;

  String? _token;
  int? _intent;
  int? _discordRestHttpVersion;
  int? _discordWssVersion;
  AllowedMentions? _allowedMentions;
  InteractionAddress? _interactionAddress;
  ShardPlan? _shardPlan;
  IdentifyLimiterContract? _identifyLimiter;
  int? _maxReconnectAttempts;
  Duration _maxReconnectDelay = const Duration(seconds: 60);

  ClientBuilder setToken(String token) {
    _token = token;
    return this;
  }

  ClientBuilder setIntent(int intent) {
    _intent = intent;
    return this;
  }

  ClientBuilder setDiscordRestHttpVersion(int version) {
    _discordRestHttpVersion = version;
    return this;
  }

  ClientBuilder setDiscordWssVersion(int version) {
    _discordWssVersion = version;
    return this;
  }

  ClientBuilder setEncoder(WebsocketEncoder encoding) {
    _wssEncoder = encoding;
    return this;
  }

  /// Sets the mentions allowed to ping in every message the bot sends or edits.
  ///
  /// `MessageBuilder.allowedMentions` replaces it for one message. Without a
  /// call to this method, Discord pings every mention of the content.
  ///
  /// ```dart
  /// ClientBuilder().setAllowedMentions(const AllowedMentions.none());
  /// ```
  ClientBuilder setAllowedMentions(AllowedMentions mentions) {
    _allowedMentions = mentions;
    return this;
  }

  /// Receives the interactions over HTTP, on [port], instead of opening the
  /// gateway.
  ///
  /// Commands, components and guards work as usual. No other event arrives, and
  /// `INTENT` is not needed. [build] throws a [StateError] when a cache is set,
  /// because nothing would keep it up to date.
  ///
  /// The server speaks HTTP without TLS: place it behind a proxy, then save the
  /// public address of the proxy as *Interactions Endpoint URL* in the Discord
  /// developer portal, while the bot runs.
  ///
  /// [address] is an `InternetAddress` or a host name, all the IPv4 addresses
  /// of the machine by default.
  ///
  /// The guild commands of a guild that adds the bot are registered at the next
  /// start of the bot. Global commands have no such delay.
  /// ```dart
  /// final client = ClientBuilder()
  ///     .receiveInteractionsOverHttp(port: 8080)
  ///     .registerProvider(MyProvider.new)
  ///     .build();
  /// await client.run();
  /// ```
  ClientBuilder receiveInteractionsOverHttp({
    int port = 8080,
    Object? address,
  }) {
    _interactionAddress = (
      host: address ?? InternetAddress.anyIPv4,
      port: port,
    );
    return this;
  }

  /// Opens the shards [ids], among the [total] shards of the bot, so that the
  /// other ones run in other processes.
  ///
  /// Each shard must be in one process, and every process must have the same
  /// [total]. Without this method, the process opens every shard.
  ///
  /// The global commands, the recurring jobs of the scheduler and the events
  /// without a guild (direct messages, entitlements) are handled by the process
  /// of shard 0: see [Client.isPrimary]. A storage shared by the processes, set
  /// with [setStorage], keeps the scheduled tasks and the settings of guilds.
  ///
  /// Discord limits how often the shards of a bot start a session.
  /// [identifyLimiter] holds this limit across the processes. Without it, start
  /// the processes one after the other.
  /// ```dart
  /// final process = int.parse(Platform.environment['PROCESS_INDEX']!);
  /// ClientBuilder().setShards(total: 4, ids: [process * 2, process * 2 + 1]);
  /// ```
  /// Throws an [ArgumentError] when [ids] is empty, or has an id that is not
  /// between 0 and [total] - 1.
  ClientBuilder setShards({
    required int total,
    required Iterable<int> ids,
    ConstructableWithArgs<IdentifyLimiterContract, Env>? identifyLimiter,
  }) {
    _shardPlan = ShardPlan(total: total, ids: ids);
    _identifyLimiter = identifyLimiter?.call(env);
    return this;
  }

  /// Sets how a shard reconnects after a network failure: it waits longer after
  /// each failure, up to [maxDelay], and never gives up unless [maxAttempts] is
  /// set.
  ///
  /// A close code that retrying cannot fix, such as an invalid token, stops the
  /// shard at once.
  /// ```dart
  /// ClientBuilder().setReconnection(maxAttempts: 20, maxDelay: Duration(minutes: 2));
  /// ```
  /// Throws an [ArgumentError] when [maxAttempts] is below 1, or [maxDelay] is
  /// not positive.
  ClientBuilder setReconnection({
    int? maxAttempts,
    Duration maxDelay = const Duration(seconds: 60),
  }) {
    if (maxAttempts != null && maxAttempts < 1) {
      throw ArgumentError.value(
        maxAttempts,
        'maxAttempts',
        'must be at least 1',
      );
    }
    if (maxDelay <= Duration.zero) {
      throw ArgumentError.value(maxDelay, 'maxDelay', 'must be positive');
    }
    _maxReconnectAttempts = maxAttempts;
    _maxReconnectDelay = maxDelay;
    return this;
  }

  ClientBuilder setCache(
    ConstructableWithArgs<CacheProviderContract, Env> cache, {
    CacheConfig? config,
  }) {
    _cacheConfig = config ?? CacheConfig.defaults();
    _cache = cache(env)..config = _cacheConfig;
    return this;
  }

  /// Sets where the bot keeps its scheduled tasks and the settings of guilds.
  ///
  /// Without it they are kept in memory and lost when the bot stops.
  ///
  /// ```dart
  /// ClientBuilder().setStorage((env) => FileStorage('data/bot.json'));
  /// ```
  ClientBuilder setStorage(
    ConstructableWithArgs<StorageContract, Env> storage,
  ) {
    _storage = storage(env);
    return this;
  }

  ClientBuilder setLogger(ConstructableWithArgs<LoggerContract, Env> logger) {
    _logger = logger(env);
    return this;
  }

  /// An [EnvSchema] carries no variable name, so it cannot be validated on its
  /// own and this method has no effect.
  @Deprecated('Use validateEnvironmentOf, which validates at build().')
  ClientBuilder validateEnvironment(List<EnvSchema> schema) {
    return this;
  }

  /// Validates the environment against each [DefineEnvironment] produced by
  /// [definitions] when [build] runs. A missing or invalid variable makes
  /// [build] throw.
  ClientBuilder validateEnvironmentOf(
    List<DefineEnvironment Function()> definitions,
  ) {
    _definitions.addAll(definitions);
    return this;
  }

  ClientBuilder registerProvider<T extends ProviderContract>(
    T Function(Client) provider,
  ) {
    _providers.add(provider);
    return this;
  }

  void _validateEnvironment() {
    env.defineOf(
      () => AppEnv(
        token: _token == null,
        intent: _intent == null && _interactionAddress == null,
        discordRestHttpVersion: _discordRestHttpVersion == null,
        discordWssVersion: _discordWssVersion == null,
      ),
    );
    for (final definition in _definitions) {
      env.defineOf(definition);
    }
  }

  Client build() {
    if (_interactionAddress != null && _shardPlan != null) {
      throw StateError(
        'setShards cannot be used with receiveInteractionsOverHttp, which opens '
        'no shard.',
      );
    }
    if (_interactionAddress != null && _cache != null) {
      throw StateError(
        'setCache cannot be used with receiveInteractionsOverHttp: without the '
        'gateway, no event keeps the cache up to date.',
      );
    }
    _validateEnvironment();

    final composition = composeApp(
      env: env,
      logger: _logger,
      cache: _cache,
      storage: _storage,
      cacheConfig: _cacheConfig,
      token: _token,
      intent: _intent,
      discordRestHttpVersion: _discordRestHttpVersion,
      discordWssVersion: _discordWssVersion,
      wssEncoder: _wssEncoder,
      allowedMentions: _allowedMentions,
      interactionAddress: _interactionAddress,
      shardPlan: _shardPlan,
      identifyLimiter: _identifyLimiter,
      maxReconnectAttempts: _maxReconnectAttempts,
      maxReconnectDelay: _maxReconnectDelay,
    );
    final appState = composition.appState;

    // Mirror AppState into the IoC for end-user DX. The core itself never
    // reads from these bindings; they exist so user handlers/commands/
    // providers can keep using `container.resolve<T>()`.
    final cacheProvider = _cache;
    ioc.bind<CacheConfig>(() => _cacheConfig);
    if (cacheProvider != null) {
      ioc.bind<CacheProviderContract>(() => cacheProvider);
    }
    ioc
      ..bind<LoggerContract>(() => appState.logger)
      ..bind<HttpClientContract>(() => appState.httpClient)
      ..bind<Kernel>(() => appState.kernel)
      ..bind<GlobalStateManager>(() => appState.globalState)
      ..bind<StorageContract>(() => appState.kernel.storage)
      ..bind<Scheduler>(() => appState.kernel.scheduler)
      ..bind<MarshallerContract>(() => appState.marshaller)
      ..bind<DataStoreContract>(() => appState.dataStore)
      ..bind<CommandInteractionManagerContract>(() => appState.commandManager)
      ..bind<WebsocketOrchestratorContract>(() => appState.wss)
      ..bind<InteractiveComponentManagerContract>(
        () => appState.interactiveComponent,
      )
      ..bindLazy<Bot>(
        () =>
            appState.kernel.runtimeState.bot ??
            (throw StateError(
              'Bot is not yet available — wait for the gateway READY event before resolving Bot from the container.',
            )),
      )
      ..require<LoggerContract>()
      ..require<HttpClientContract>()
      ..require<Kernel>()
      ..require<MarshallerContract>()
      ..require<DataStoreContract>()
      ..require<CommandInteractionManagerContract>()
      ..require<WebsocketOrchestratorContract>()
      ..require<InteractiveComponentManagerContract>()
      ..validateBindings();

    final client = Client(
      appState.kernel,
      rest: appState.dataStore,
      commandManager: appState.commandManager,
      cache: appState.marshaller.cache,
    );

    for (final provider in _providers) {
      appState.providerManager.register(provider(client));
    }

    return client;
  }
}
