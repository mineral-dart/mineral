import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/commands/command_declaration_bucket.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/utils/listenable.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/event_bucket.dart';
import 'package:mineral/src/domains/events/types/listenable_event.dart';

final class Client {
  final Kernel _kernel;

  final EventBucket events;

  final CommandBucket commands;

  final DataStoreContract rest;

  final CommandInteractionManagerContract _commands;

  final CacheProviderContract? _cache;

  IocContainer get container => ioc;

  LoggerContract get logger => _kernel.logger;

  WebsocketOrchestratorContract get wss => _kernel.wss;

  InteractiveComponentService get components => _kernel.interactiveComponent;

  Client(
    Kernel kernel, {
    required this.rest,
    required CommandInteractionManagerContract commandManager,
    CacheProviderContract? cache,
  }) : events = EventBucket(kernel),
       commands = CommandBucket(commandManager),
       _commands = commandManager,
       _cache = cache,
       _kernel = kernel;

  void register<T>(Listenable Function() constructor) {
    final instance = constructor();

    return switch (instance) {
      final CommandContract command => _commands.addCommand(command.build()),
      final GlobalState state => _kernel.globalState.register<T>(state as T),
      final Provider provider => _kernel.providerManager.register(provider),
      final ListenableEvent event => _kernel.eventListener.listen(
        event: event.event,
        handle: event.handler,
        customId: event.customId,
      ),
      final InteractiveComponent component =>
        _kernel.interactiveComponent.register(component),
      _ => throw ArgumentError(
        '${instance.runtimeType} cannot be registered: expected a command, '
        'an event, a component, a provider or a global state',
      ),
    };
  }

  set onCommandError(void Function(CommandFailure failure) handler) {
    _commands.onCommandError = handler;
  }

  /// Called when the handler of an interactive component throws.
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
    _kernel.wss.onFatalError = handler;
  }

  Future<void> init() async {
    await _cache?.init();
    await _kernel.init();
  }

  Future<void> dispose() => _kernel.dispose();
}
