import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/events/event_listener.dart';
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
import 'package:mineral/src/domains/providers/provider_manager.dart';

/// Aggregate of every framework service produced by [ClientBuilder.build]
/// (defined in `client_builder.dart`). Built once in the Composition Root,
/// passed around the core, and mirrored into the IoC container for end-user
/// DX.
///
/// The core itself never reads from the IoC — internal classes receive their
/// dependencies through constructors. The IoC mirror exists purely so user
/// handlers, commands, and providers can keep using
/// `container.resolve<T>()` to look up framework services.
final class AppState({
  required final LoggerContract logger,
  required final HttpClientContract httpClient,
  required final CacheProviderContract? cache,
  required final CacheConfig cacheConfig,
  required final MarshallerContract marshaller,
  required final DataStoreContract dataStore,
  required final WebsocketOrchestratorContract wss,
  required final PacketListenerContract packetListener,
  required final EventListenerContract eventListener,
  required final ProviderManagerContract providerManager,
  required final GlobalStateManager globalState,
  required final InteractiveComponentManagerContract interactiveComponent,
  required final CommandInteractionManagerContract commandManager,
  required final Kernel kernel,
}) {
  /// Bot identity, populated by [ReadyPacket] once the gateway sends READY.
  /// Null until then; downstream packet listeners that need it (e.g.
  /// `GuildCreatePacket`) read this slot at runtime.
  Bot? bot;
}
