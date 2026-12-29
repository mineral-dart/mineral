import 'dart:async';
import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/infrastructure/internals/wss/builders/discord_message_builder.dart';
import 'package:mineral/src/infrastructure/internals/wss/local_identify_limiter.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_isolate_message_transfert.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
const _requestQueueTtl = Duration(seconds: 30);

final class WebsocketOrchestrator implements WebsocketOrchestratorContract {
  final List<RequestQueueEntry> _requestQueue = [];

  @override
  List<RequestQueueEntry> get requestQueue => List.unmodifiable(_requestQueue);

  @override
  void addToRequestQueue(RequestQueueEntry entry) {
    _requestQueue.add(entry);
  }

  @override
  RequestQueueEntry? findInRequestQueue(String uid) {
    for (final entry in _requestQueue) {
      if (entry.uid == uid) {
        return entry;
      }
    }
    return null;
  }

  @override
  void removeFromRequestQueue(RequestQueueEntry entry) {
    _requestQueue.remove(entry);
  }

  void _addToRequestQueueWithTtl(RequestQueueEntry entry) {
    addToRequestQueue(entry);
    Future.delayed(_requestQueueTtl, () {
      final stale = findInRequestQueue(entry.uid);
      if (stale != null) {
        removeFromRequestQueue(stale);
        if (!stale.completer.isCompleted) {
          stale.completer.completeError(
            TimeoutException(
              'Request queue entry ${stale.uid} timed out',
              _requestQueueTtl,
            ),
          );
        }
      }
    });
  }

  final HttpClientContract _httpClient;

  final LoggerContract _logger;

  final ShardPlan? _plan;

  final IdentifyLimiterContract _identifyLimiter;

  int? _totalShards;

  int _maxConcurrency = 1;

  bool _isClosed = false;

  @override
  final ShardingConfigContract config;

  @override
  final Map<int, Shard> shards = {};

  /// Callback invoked by [Shard] when the gateway closes with a fatal code.
  /// Set by [Kernel] after construction to break the otherwise-circular
  /// dependency between the orchestrator (built first) and the kernel
  /// (built later, owns dispose).
  @override
  Future<void> Function()? onFatalDisconnect;

  @override
  void Function(FatalGatewayException error)? onFatalError;

  WebsocketOrchestrator(
    this.config, {
    required LoggerContract logger,
    required HttpClientContract httpClient,
    ShardPlan? plan,
    IdentifyLimiterContract? identifyLimiter,
  }) : _logger = logger,
       _httpClient = httpClient,
       _plan = plan,
       _identifyLimiter = identifyLimiter ?? LocalIdentifyLimiter();

  @override
  void send(WebsocketIsolateMessageTransfert message) {
    _logger.trace('Sending message to all shards ${message.toJson()}');

    return switch (message.type) {
      MessageTransfertType.send => _sendToShards(message),
      MessageTransfertType.request => _requestMessage(message),
      _ => _logger.warn('Unknown message transfert type ${message.type}'),
    };
  }

  void _sendToShards(WebsocketIsolateMessageTransfert message) {
    shards.forEach(
      (_, shard) => shard.client.send(json.encode(message.payload)),
    );
  }

  void _requestMessage(WebsocketIsolateMessageTransfert message) {
    _addToRequestQueueWithTtl((
      uid: message.uid!,
      targetKeys: message.targetKeys,
      completer: message.completer!,
    ));

    _sendToShards(message);
  }

  @override
  void setBotPresence(
    List<BotActivity>? activities,
    StatusType? status,
    bool? afk,
  ) {
    final message = ShardMessageBuilder()
      ..setOpCode(OpCode.presenceUpdate)
      ..append(
        'since',
        afk == true ? DateTime.now().millisecondsSinceEpoch : null,
      )
      ..append(
        'activities',
        activities != null
            ? activities.map((element) => element.toJson()).toList()
            : [],
      )
      ..append(
        'status',
        status != null ? status.toString() : StatusType.online.toString(),
      )
      ..append('afk', afk ?? false);

    send(WebsocketIsolateMessageTransfert.send(message.toJson()));
  }

  /// Returns the shard index responsible for a given guild.
  /// Formula: shard_id = (guild_id >> 22) % num_shards
  static int shardIndexForGuild(String guildId, int shardCount) {
    if (shardCount <= 0) {
      return 0;
    }
    return (int.parse(guildId) >> 22) % shardCount;
  }

  /// Throws when the guild is served by the shard of another process: Discord
  /// would not answer.
  int _shardForGuild(String guildId) {
    final index = shardIndexForGuild(
      guildId,
      _plan?.total ?? _totalShards ?? shards.length,
    );
    if (_plan case final plan? when !plan.owns(index)) {
      throw StateError(
        'The guild $guildId is served by the shard $index, which runs in '
        'another process.',
      );
    }
    return index;
  }

  @override
  Future<Presence> getMemberPresence(String guildId, String id) async {
    final completer = Completer<Presence>();
    final uid = _uuid.v4();
    final message = ShardMessageBuilder()
      ..setOpCode(OpCode.requestGuildMember)
      ..append('guild_id', guildId)
      ..append('user_ids', [id])
      ..append('limit', 0)
      ..append('presences', true)
      ..append('nonce', uid);

    final targetIndex = _shardForGuild(guildId);
    final targetShard = shards[targetIndex];

    if (targetShard != null) {
      _addToRequestQueueWithTtl((
        uid: uid,
        targetKeys: ['presences'],
        completer: completer,
      ));
      unawaited(targetShard.client.send(json.encode(message.toJson())));
    } else {
      _logger.warn(
        'Shard $targetIndex not found for guild $guildId, broadcasting',
      );
      send(
        WebsocketIsolateMessageTransfert.request(
          payload: message.toJson(),
          uid: uid,
          completer: completer,
          targetKeys: ['presences'],
        ),
      );
    }

    return completer.future;
  }

  @override
  void requestChannelInfo(
    String guildId, {
    List<String> fields = const ['status', 'voice_start_time'],
  }) {
    final message = ShardMessageBuilder()
      ..setOpCode(OpCode.requestChannelInfo)
      ..append('guild_id', guildId)
      ..append('fields', fields);

    final targetIndex = _shardForGuild(guildId);
    final targetShard = shards[targetIndex];

    if (targetShard != null) {
      targetShard.client.send(json.encode(message.toJson()));
    } else {
      _logger.warn(
        'Shard $targetIndex not found for guild $guildId, broadcasting',
      );
      send(WebsocketIsolateMessageTransfert.send(message.toJson()));
    }
  }

  @override
  Future<Map<String, dynamic>> getWebsocketEndpoint() async {
    final request = Request.json(endpoint: '/gateway/bot');
    final response = await _httpClient.get(request);

    return switch (response.statusCode) {
      int() when _httpClient.status.isSuccess(response.statusCode) =>
        response.body as Map<String, dynamic>,
      401 => throw TokenException('This token is invalid or expired'),
      _ => throw HttpStatusException(response.statusCode, response.bodyString),
    };
  }

  @override
  Future<void> createShards(RunningStrategy strategy) async {
    final response = await getWebsocketEndpoint();

    final endpoint = response['url'];
    if (endpoint is! String) {
      throw StateError('Gateway response missing valid "url" field: $response');
    }
    final shardCount = response['shards'];
    if (shardCount is! int) {
      throw StateError(
        'Gateway response missing valid "shards" field: $response',
      );
    }

    final sessionLimit =
        response['session_start_limit'] as Map<String, dynamic>?;
    final int remaining = (sessionLimit?['remaining'] as int?) ?? 1;
    final int resetAfter = (sessionLimit?['reset_after'] as int?) ?? 0;
    final int maxConcurrency = (sessionLimit?['max_concurrency'] as int?) ?? 1;

    _logger.trace(
      'Gateway session_start_limit: remaining=$remaining, '
      'reset_after=${resetAfter}ms, max_concurrency=$maxConcurrency',
    );

    if (remaining <= 0) {
      throw StateError(
        'No remaining gateway sessions. Reset after ${resetAfter}ms.',
      );
    }

    final totalShards = _plan?.total ?? config.shardCount ?? shardCount;
    _totalShards = totalShards;
    _maxConcurrency = maxConcurrency;

    await _identifyLimiter.init();

    final ids = _plan?.ids ?? List.generate(totalShards, (index) => index);
    for (final id in ids) {
      await _identifyLimiter.acquire(id % maxConcurrency);
      if (_isClosed) {
        return;
      }

      final shard = shards[id] = Shard(
        shardName: 'shard #$id',
        shardIndex: id,
        shardCount: totalShards,
        url: config.gatewayUrl(endpoint),
        wss: this,
        logger: _logger,
        strategy: strategy,
        waitForIdentify: () => _waitForIdentify(id),
      );

      await shard.init();
    }
  }

  /// A limiter that fails must not keep the shard offline: an IDENTIFY that
  /// Discord refuses is tried again.
  Future<void> _waitForIdentify(int shard) async {
    try {
      await _identifyLimiter.acquire(shard % _maxConcurrency);
      // ignore: avoid_catches_without_on_clauses, the limiter can come from the user
    } catch (error) {
      _logger.warn('The shard #$shard identifies without the limiter: $error');
    }
  }

  /// Opens no more connection, and releases the identify limiter.
  Future<void> close() async {
    _isClosed = true;
    for (final shard in shards.values) {
      shard.authentication.shutdown();
    }
    try {
      await _identifyLimiter.dispose();
      // ignore: avoid_catches_without_on_clauses, the limiter can come from the user
    } catch (error) {
      _logger.error('Error disposing the identify limiter: $error');
    }
  }
}
