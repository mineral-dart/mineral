import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_isolate_message_transfert.dart';

typedef RequestQueueEntry = ({
  String uid,
  List<String> targetKeys,
  Completer completer,
});

abstract class WebsocketOrchestratorContract {
  List<RequestQueueEntry> get requestQueue;

  void addToRequestQueue(RequestQueueEntry entry);

  RequestQueueEntry? findInRequestQueue(String uid);

  void removeFromRequestQueue(RequestQueueEntry entry);

  ShardingConfigContract get config;

  Map<int, ShardContract> get shards;

  /// Optional callback invoked when a shard encounters a fatal, non-recoverable
  /// gateway error. Set by the application layer (e.g. [Kernel]) after
  /// construction to handle teardown (dispose, exit, etc.).
  Future<void> Function()? get onFatalDisconnect;

  /// Receives the fatal gateway error before [onFatalDisconnect] runs.
  void Function(FatalGatewayException error)? onFatalError;

  void send(WebsocketIsolateMessageTransfert message);

  void setBotPresence(
    List<BotActivity>? activity,
    StatusType? status,
    bool? afk,
  );

  Future<Presence> getMemberPresence(String guildId, String id);

  /// Requests ephemeral channel data (voice status, voice start time) for a
  /// guild. Discord answers with a `CHANNEL_INFO` dispatch.
  void requestChannelInfo(
    String guildId, {
    List<String> fields = const ['status', 'voice_start_time'],
  });

  Future<Map<String, dynamic>> getWebsocketEndpoint();

  Future<void> createShards(RunningStrategy strategy);
}
