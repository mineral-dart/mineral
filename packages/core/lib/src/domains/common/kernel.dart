import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/container/ioc_container.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/event_listener.dart';
import 'package:mineral/src/domains/events/intent_check.dart';
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
import 'package:mineral/src/domains/providers/provider_manager.dart';
import 'package:mineral/src/domains/scheduler/scheduler.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/infrastructure/internals/wss/running_strategies/default_running_strategy.dart';

final class Kernel {
  final _watch = Stopwatch();

  final WebsocketOrchestratorContract wss;

  final LoggerContract logger;

  final HttpClientContract httpClient;

  final PacketListenerContract packetListener;

  final EventListenerContract eventListener;

  final ProviderManagerContract providerManager;

  late final RunningStrategy runningStrategy;

  final GlobalStateManagerContract globalState;

  InteractiveComponentManagerContract interactiveComponent;

  final RuntimeState runtimeState;

  final CacheProviderContract? cache;

  final StorageContract storage;

  /// The shards of this process, or `null` when it has them all.
  final ShardPlan? shardPlan;

  late final Scheduler scheduler = Scheduler(
    storage: storage,
    logger: logger,
    shardPlan: shardPlan,
  );

  final void Function()? _onDisposed;

  final Future<void> Function()? _onDisposing;

  Future<void>? _disposal;

  bool get _isDisposing => _disposal != null;

  bool _isStarted = false;

  /// Whether every shard was asked to connect.
  bool get isStarted => _isStarted;

  final Completer<void> _disposed = Completer();

  /// Completes when [dispose] is done, whoever called it.
  Future<void> get disposed => _disposed.future;

  Kernel({
    required this.logger,
    required this.httpClient,
    required this.packetListener,
    required this.eventListener,
    required this.providerManager,
    required this.globalState,
    required this.interactiveComponent,
    required this.wss,
    required this.runtimeState,
    this.cache,
    StorageContract? storage,
    this.shardPlan,
    Future<void> Function()? onDisposing,
    void Function()? onDisposed,
  }) : storage = storage ?? MemoryStorage(),
       _onDisposing = onDisposing,
       _onDisposed = onDisposed {
    _watch.start();
    httpClient.config.headers.add(
      Header.authorization('Bot ${wss.config.token}'),
    );
  }

  /// Stops at the first step that ends after [dispose] was called.
  Future<void> init() async {
    if (_isDisposing) {
      return;
    }

    try {
      await storage.init();
    } on Exception catch (e) {
      logger.error('Failed to initialize the storage: $e');
      rethrow;
    }

    if (_isDisposing) {
      return;
    }

    try {
      await providerManager.ready();
    } on Exception catch (e) {
      logger.error('Failed to initialize providers: $e');
      rethrow;
    }

    if (_isDisposing) {
      return;
    }

    _checkIntents();

    runningStrategy = DefaultRunningStrategy(
      packetListener.dispatcher,
      logger: logger,
    );

    try {
      await runningStrategy.init(wss.createShards);
    } on Exception catch (e) {
      logger.error('Failed to initialize WebSocket connection: $e');
      try {
        await providerManager.dispose();
      } on Exception catch (disposeError) {
        logger.error(
          'Additionally, providerManager.dispose() failed: $disposeError',
        );
      }
      rethrow;
    }

    if (_isDisposing) {
      return;
    }

    _isStarted = true;

    await scheduler.start();
  }

  void _checkIntents() {
    final check = IntentCheck(
      intents: wss.config.intent,
      listened: Event.values
          .where(eventListener.dispatcher.hasListener)
          .toSet(),
    );
    check.missing.forEach(logger.warn);
    check.unused.forEach(logger.info);
  }

  /// Idempotent: later and concurrent calls return the same future.
  Future<void> dispose() =>
      _disposal ??= _dispose().whenComplete(_disposed.complete);

  Future<void> _dispose() async {
    await _onDisposing?.call();

    for (final shard in wss.shards.values) {
      shard.authentication.shutdown();
    }
    runtimeState.waits.dispose();
    runtimeState.confirmations.dispose();

    await scheduler.dispose();

    packetListener.dispose();
    eventListener.dispose();

    for (final shard in wss.shards.values) {
      try {
        await shard.client.disconnect();
      } on Exception catch (e) {
        logger.error('Error disconnecting ${shard.shardName}: $e');
      }
    }

    await providerManager.dispose();

    try {
      await cache?.dispose();
    } on Exception catch (e) {
      logger.error('Error disposing the cache: $e');
    }

    try {
      await storage.dispose();
    } on Exception catch (e) {
      logger.error('Error disposing the storage: $e');
    }

    await ioc.dispose();
    _onDisposed?.call();
  }
}
