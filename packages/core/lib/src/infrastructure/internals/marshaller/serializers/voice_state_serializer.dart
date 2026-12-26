import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/voice_states.dart';

final class VoiceStateSerializer implements SerializerContract<VoiceState> {
  final EntityContext _ctx;

  VoiceStateSerializer(this._ctx);

  @override
  Future<Map<String, dynamic>> normalize(Map<String, dynamic> json) async =>
      VoiceStates.trim(json);

  @override
  Future<VoiceState> serialize(Map<String, dynamic> json) async {
    return VoiceState(
      ctx: _ctx,
      guildId: Snowflake.parse(json['guild_id']),
      channelId: Snowflake.nullable(json['channel_id'] as String?),
      userId: Snowflake.parse(json['user_id']),
      sessionId: json['session_id'] as String?,
      isDeaf: json['deaf'] as bool,
      isMute: json['mute'] as bool,
      isSelfDeaf: json['self_deaf'] as bool,
      isSelfMute: json['self_mute'] as bool,
      hasSelfVideo: json['self_video'] as bool,
      isSuppress: json['suppress'] as bool,
      requestToSpeakTimestamp: json['request_to_speak_timestamp'] != null
          ? DateTime.parse(json['request_to_speak_timestamp'] as String)
          : null,
    );
  }

  @override
  Map<String, dynamic> deserialize(VoiceState state) {
    return {
      'guild_id': state.guildId.value,
      'channel_id': state.channelId?.value,
      'user_id': state.userId.value,
      'session_id': state.sessionId,
      'deaf': state.isDeaf,
      'mute': state.isMute,
      'self_deaf': state.isSelfDeaf,
      'self_mute': state.isSelfMute,
      'self_stream': state.hasSelfVideo,
      'suppress': state.isSuppress,
      'request_to_speak_timestamp': state.requestToSpeakTimestamp
          ?.toIso8601String(),
    };
  }
}
