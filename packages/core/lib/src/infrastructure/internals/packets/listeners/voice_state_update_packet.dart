import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

/// Single listener for `VOICE_STATE_UPDATE`.
///
/// Derives every voice event from the single transition computed by
/// `VoiceStateUpdateCacheListener`. It replaces the
/// former connect, join, move, leave and disconnect listeners.
///
/// `b` is the cached previous state, `b.ch` its channel, `ch` the channel of
/// the incoming payload, `a` the serialized incoming state.
///
/// | Event               | Fires when                                         | Payload                  |
/// |---------------------|----------------------------------------------------|--------------------------|
/// | `voiceConnect`      | `ch != null` and `b == null`                       | `(state: a)`             |
/// | `voiceJoin`         | `ch != null` and (`b == null` or `b.ch != ch`)     | `(state: a)`             |
/// | `voiceMove`         | `b != null`, `b.ch != null` and `ch != null`       | `(before: b, after: a)`  |
/// | `voiceLeave`        | `b != null`, `b.ch != null` and `b.ch != ch`       | `(state: b)`             |
/// | `voiceDisconnect`   | `ch == null` and `b != null`                       | `(state: b)`             |
/// | `voiceStateUpdate`  | always                                             | `(state: a)`             |
///
/// Cache effects: `ch != null` writes the new state once; `ch == null`
/// invalidates the entry and does not write.
///
/// Deliberately preserved from the former listeners: `voiceMove` also fires
/// when the channel is unchanged (mute/deaf updates).
///
/// Intentional difference: the former leave listener invalidated the entry on
/// a channel move, racing with the write of the new state. The entry is now
/// only invalidated on disconnect.
final class VoiceStateUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.voiceStateUpdate;

  @override
  Set<Event> get events => const {
    Event.voiceDisconnect,
    Event.voiceLeave,
    Event.voiceStateUpdate,
    Event.voiceConnect,
    Event.voiceJoin,
    Event.voiceMove,
  };

  final MarshallerContract _marshaller;

  VoiceStateUpdatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;
    final serializer = _marshaller.serializers.voice;
    final (before: rawBefore, after: rawAfter) = change;
    final before = rawBefore != null
        ? await serializer.serialize(rawBefore)
        : null;
    final after = await serializer.serialize(rawAfter);
    final channelId = payload['channel_id'];

    if (channelId == null) {
      if (before != null) {
        dispatch<VoiceDisconnectArgs>(
          event: Event.voiceDisconnect,
          payload: (state: before),
        );
        if (before.channelId != null) {
          dispatch<VoiceLeaveArgs>(
            event: Event.voiceLeave,
            payload: (state: before),
          );
        }
      }

      dispatch<VoiceStateUpdateArgs>(
        event: Event.voiceStateUpdate,
        payload: (state: after),
      );
      return;
    }

    final hadChannel = before != null && before.channelId != null;
    final changedChannel =
        rawBefore == null || rawBefore['channel_id'] != channelId;

    if (before == null) {
      dispatch<VoiceConnectArgs>(
        event: Event.voiceConnect,
        payload: (state: after),
      );
    }

    if (changedChannel) {
      dispatch<VoiceJoinArgs>(event: Event.voiceJoin, payload: (state: after));
    }

    if (hadChannel) {
      dispatch<VoiceMoveArgs>(
        event: Event.voiceMove,
        payload: (before: before, after: after),
      );
    }

    dispatch<VoiceStateUpdateArgs>(
      event: Event.voiceStateUpdate,
      payload: (state: after),
    );

    if (hadChannel && changedChannel) {
      dispatch<VoiceLeaveArgs>(
        event: Event.voiceLeave,
        payload: (state: before),
      );
    }
  }
}
