import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class VoiceStateUpdateCacheListener
    implements CacheListener<CacheChange>, KeepsState {
  final MarshallerContract _marshaller;

  VoiceStateUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async => _marshaller
      .serializers
      .voiceStates
      .update(message.payload as Map<String, dynamic>);
}
