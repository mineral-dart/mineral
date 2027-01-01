import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
// ignore: implementation_imports
import 'package:mineral/src/infrastructure/internals/wss/websocket_isolate_message_transfert.dart';

import 'fake_sharding_config.dart';

final class FakeWebsocketOrchestrator extends WebsocketOrchestratorContract {
  final FakeShardingConfig _config;

  FakeWebsocketOrchestrator({int intents = Intent.all})
    : _config = FakeShardingConfig(intent: intents);

  @override
  final List<RequestQueueEntry> requestQueue = [];

  @override
  void addToRequestQueue(RequestQueueEntry entry) => requestQueue.add(entry);

  @override
  RequestQueueEntry? findInRequestQueue(String uid) {
    for (final entry in requestQueue) {
      if (entry.uid == uid) {
        return entry;
      }
    }
    return null;
  }

  @override
  void removeFromRequestQueue(RequestQueueEntry entry) =>
      requestQueue.remove(entry);

  @override
  ShardingConfigContract get config => _config;

  @override
  Map<int, ShardContract> get shards => {};

  @override
  Future<void> Function()? onFatalDisconnect;

  @override
  void send(WebsocketIsolateMessageTransfert message) {}

  @override
  void setBotPresence(
    List<BotActivity>? activity,
    StatusType? status,
    bool? afk,
  ) {}

  @override
  Future<Map<String, dynamic>> getWebsocketEndpoint() async => {};

  @override
  Future<void> createShards(RunningStrategy strategy) async {}

  @override
  void requestChannelInfo(
    String guildId, {
    List<String> fields = const ['status', 'voice_start_time'],
  }) {}

  @override
  Future<Presence> getMemberPresence(String guildId, String id) =>
      throw UnimplementedError();
}
