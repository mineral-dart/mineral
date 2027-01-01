import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class VoiceStateUpdateCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<CacheChange>, KeepsState {
  @override
  Future<CacheChange> update(ShardMessage message) async => _marshaller
      .serializers
      .voiceStates
      .update(message.payload as Map<String, dynamic>);
}
