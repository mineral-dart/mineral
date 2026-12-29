import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/bot/bot.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ReadyPacket implements ListenablePacket {
  @override
  PacketType get packetType => PacketType.ready;

  /// Memoizes the one-time cache clear and global command registration.
  ///
  /// One [ReadyPacket] instance is shared by every shard, and
  /// `PacketDispatcher.listen` runs handlers without serialization, so two
  /// shards' READY events can overlap. `??=` assigns the `Future` before any
  /// other code runs: a concurrent READY joins the work in progress instead of
  /// repeating it.
  Future<void>? _cacheClear;

  /// Completes with `false` when the registration failed. It is then dropped,
  /// so the next READY tries again.
  Future<bool>? _registration;

  final MarshallerContract _marshaller;
  final CommandInteractionManagerContract _commandManager;
  final WebsocketOrchestratorContract _wss;
  final RuntimeState _runtimeState;
  final CacheConfig? _cacheConfig;
  final bool _registersGlobalCommands;
  final EntityContext _entityContext;

  ReadyPacket({
    required MarshallerContract marshaller,
    required CommandInteractionManagerContract commandManager,
    required WebsocketOrchestratorContract wss,
    required RuntimeState runtimeState,
    required EntityContext entityContext,
    CacheConfig? cacheConfig,
    bool registersGlobalCommands = true,
  }) : _marshaller = marshaller,
       _commandManager = commandManager,
       _wss = wss,
       _runtimeState = runtimeState,
       _entityContext = entityContext,
       _cacheConfig = cacheConfig,
       _registersGlobalCommands = registersGlobalCommands;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    // Bot is created at runtime from the gateway's READY payload and stored
    // in the shared [RuntimeState] for downstream consumers (GuildCreatePacket,
    // Interaction).
    final bot = _runtimeState.bot ??= Bot.fromJson(
      message.payload as Map<String, dynamic>,
      wss: _wss,
      entityContext: _entityContext,
    );

    // The clear runs first, with nothing awaited ahead of it: Discord streams
    // GUILD_CREATE right after READY, and an earlier await would let it fill
    // the cache before the clear empties it.
    await (_cacheClear ??= _maybeClearCache());

    final registration = _registration ??= _registerCommands(bot);
    if (!await registration && identical(_registration, registration)) {
      _registration = null;
    }

    dispatch<ReadyArgs>(event: Event.ready, payload: (bot: bot));
  }

  Future<bool> _registerCommands(Bot bot) async {
    if (!_registersGlobalCommands) {
      return true;
    }

    try {
      await _commandManager.registerGlobal(bot);
      return true;
    } on Exception catch (e) {
      _marshaller.logger.error('Global command registration failed: $e');
      return false;
    }
  }

  Future<void> _maybeClearCache() async {
    final config = _cacheConfig;
    if (config == null || !config.clearOnReady) {
      return;
    }

    final cache = _marshaller.cache;
    if (cache == null) {
      return;
    }

    // No jitter here (the old `staggerClearMs`-based delay is gone): any
    // delay before `clear()` only widens the race window described above.
    // The jitter existed to avoid every shard clearing independently on
    // reconnect; that no longer applies since [_cacheClear] already
    // guarantees a single clear for this client's whole lifetime.
    await cache.clear();
  }
}
