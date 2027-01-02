import 'dart:async';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/commands/command_declaration_bucket.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/utils/listenable.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/event_bucket.dart';
import 'package:mineral/src/domains/events/types/listenable_event.dart';
import 'package:mineral/src/domains/guards/guarded_event.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/outage_tolerant_cache.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';

final class Client(
  final Kernel _kernel, {
  required final DataStoreContract rest,
  required CommandInteractionManagerContract commandManager,
  final CacheProviderContract? _cache,
}) {
  final EventBucket events = EventBucket(_kernel);

  final CommandBucket commands = CommandBucket(commandManager);

  final CommandInteractionManagerContract _commands = commandManager;

  void Function(FatalGatewayException error)? _fatalHandler;

  bool _stoppedByFatalError = false;

  IocContainer get container => ioc;

  LoggerContract get logger => _kernel.logger;

  WebsocketOrchestratorContract get wss => _kernel.wss;

  InteractiveComponentService get components => _kernel.interactiveComponent;

  /// Runs tasks later, including after a restart when the bot has a storage on
  /// disk.
  ///
  /// ```dart
  /// client.scheduler.handle('unban', (task) => ...);
  /// await client.scheduler.after(Duration(days: 7), 'unban', data: {...});
  /// ```
  Scheduler get scheduler => _kernel.scheduler;

  /// The state of the shards, for the probes of a container or a status command.
  ///
  /// Mineral opens no port, the bot serves its own route:
  /// ```dart
  /// final server = await HttpServer.bind(InternetAddress.anyIPv4, 8080);
  /// server.listen((request) {
  ///   request.response
  ///     ..statusCode = client.health.isReady ? 200 : 503
  ///     ..close();
  /// });
  /// ```
  ClientHealth get health => ClientHealth(
    isStarted: _kernel.isStarted,
    shards: {
      for (final MapEntry(:key, :value) in wss.shards.entries)
        key: value.authentication.health,
    },
    isCacheAvailable: switch (_cache) {
      final OutageTolerantCache cache => cache.isAvailable,
      _ => true,
    },
  );

  /// Whether this process does the work that must happen once for the whole bot.
  ///
  /// It is the process with shard 0, and always this one without
  /// `ClientBuilder.setShards`.
  bool get isPrimary => _kernel.shardPlan?.isPrimary ?? true;

  /// Where the bot keeps its data between two runs.
  StorageContract get storage => _kernel.storage;

  this {
    _kernel.wss.onFatalError = (error) {
      _stoppedByFatalError = true;
      _fatalHandler?.call(error);
    };
  }

  void register<T>(Listenable Function() constructor) {
    final instance = constructor();

    if (instance is Guarded &&
        instance is! InteractiveComponent &&
        !isComponentEvent(instance)) {
      throw ArgumentError(
        '${instance.runtimeType} cannot be Guarded: only a component and the '
        'events of the buttons, modals and select menus run their guards',
      );
    }

    return switch (instance) {
      final CommandContract command => _commands.addCommand(command.build()),
      final GlobalState state => _kernel.globalState.register<T>(state as T),
      final Provider provider => _kernel.providerManager.register(provider),
      final ListenableEvent event => _kernel.eventListener.listen(
        event: event.event,
        handle: guardedHandlerOf(event),
        customId: event.customId,
      ),
      final InteractiveComponent component =>
        _kernel.interactiveComponent.register(component),
      final TaskHandler task => _kernel.scheduler.handle(
        task.name,
        task.handle,
      ),
      _ => throw ArgumentError(
        '${instance.runtimeType} cannot be registered: expected a command, '
        'an event, a component, a task, a provider or a global state',
      ),
    };
  }

  /// Settings of type [T] for each guild, kept in the [storage].
  ///
  /// With [eraseOnLeave], the settings of a guild are deleted when the bot
  /// leaves it. Discord does not report a departure that happens while the bot
  /// is offline.
  ///
  /// ```dart
  /// final settings = client.guildStore(
  ///   name: 'settings',
  ///   decode: Settings.fromJson,
  ///   encode: (settings) => settings.toJson(),
  ///   defaults: Settings.new,
  /// );
  /// final current = await settings.get(guild.id);
  /// ```
  GuildStore<T> guildStore<T>({
    required String name,
    required T Function(Map<String, dynamic> json) decode,
    required Map<String, dynamic> Function(T value) encode,
    required T Function() defaults,
    bool eraseOnLeave = false,
  }) {
    final store = GuildStore<T>(
      storage,
      name: name,
      decode: decode,
      encode: encode,
      defaults: defaults,
    );

    if (eraseOnLeave) {
      _kernel.packetListener.dispatcher.listen(PacketType.guildDelete, (
        message,
        _,
      ) async {
        final payload = message.payload as Map<String, dynamic>;
        if (payload['unavailable'] != true) {
          await store.delete(Snowflake.parse(payload['id']));
        }
      });
    }

    return store;
  }

  /// Called when a command, or the `onAutocomplete` of one of its options,
  /// throws. [CommandFailure.interaction] answers the member.
  set onCommandError(FutureOr<void> Function(CommandFailure failure) handler) {
    _commands.onCommandError = handler;
  }

  /// Called when the handler of an interactive component throws.
  /// [ComponentFailure.interaction] answers the member.
  set onComponentFailure(
    FutureOr<void> Function(ComponentFailure failure) handler,
  ) {
    _kernel.interactiveComponent.onComponentFailure = handler;
  }

  /// Called when the handler of an interactive component throws, before
  /// [onComponentFailure], which can also answer the member.
  set onComponentError(
    void Function(
      InteractiveComponent component,
      Object error,
      StackTrace stackTrace,
    )
    handler,
  ) {
    _kernel.interactiveComponent.onComponentError = handler;
  }

  /// Called when an event handler throws.
  set onEventError(
    void Function(Event event, Object error, StackTrace stackTrace) handler,
  ) {
    _kernel.eventListener.onEventError = handler;
  }

  /// Called when Discord closes the gateway for good, for a refused intent or a
  /// token reset while the bot runs. The client then disposes itself: the bot
  /// stays offline until a new client is started.
  ///
  /// A token already invalid at startup makes [init] throw instead.
  set onFatalError(void Function(FatalGatewayException error) handler) {
    _fatalHandler = handler;
  }

  /// Starts the bot, then disposes the client when the process receives
  /// `SIGINT` (Ctrl+C) or `SIGTERM` (`docker stop`, Kubernetes, systemd), also
  /// while the bot is starting.
  ///
  /// Completes when the client is disposed, including by [dispose] or by a fatal
  /// gateway error. After a fatal gateway error, it sets `exitCode` to 1 unless
  /// the code already set one. A second signal stops the process without
  /// waiting.
  ///
  /// Windows has no `SIGTERM`: only Ctrl+C is handled there.
  /// ```dart
  /// void main() async {
  ///   final client = ClientBuilder().build();
  ///   await client.run();
  /// }
  /// ```
  Future<void> run() async {
    final stop = Completer<void>();
    final signals = _watchSignals(stop);

    try {
      await Future.any([
        init().then((_) => Future.any([stop.future, _kernel.disposed])),
        stop.future,
      ]);
    } finally {
      for (final signal in signals) {
        await signal.cancel();
      }
    }

    await dispose();
    if (_stoppedByFatalError && exitCode == 0) {
      exitCode = 1;
    }
  }

  List<StreamSubscription<ProcessSignal>> _watchSignals(Completer<void> stop) =>
      [
        for (final signal in [
          ProcessSignal.sigint,
          if (!Platform.isWindows) ProcessSignal.sigterm,
        ])
          signal.watch().listen((signal) {
            if (!stop.isCompleted) {
              logger.info('$signal received, stopping the bot');
              stop.complete();
            }
          }),
      ];

  /// Starts the bot. The caller disposes the client, [run] does both.
  Future<void> init() async {
    await _cache?.init();
    await _kernel.init();
  }

  Future<void> dispose() => _kernel.dispose();
}
