import 'package:mineral/events.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/voice_states.dart';
import 'package:mineral/src/infrastructure/internals/packets/cache_listeners/voice_state_update_cache_listener.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_state_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_marshaller.dart';
import '../helpers/mocks.dart';
import 'helpers/packet_test_helpers.dart';

const _guildId = '123456789012345678';
const _userId = '111222333444555666';
const _channelA = '900000000000000001';
const _channelB = '900000000000000002';

Map<String, dynamic> _state(String? channelId, {bool mute = false}) => {
  'guild_id': _guildId,
  'channel_id': channelId,
  'user_id': _userId,
  'session_id': 'session',
  'deaf': false,
  'mute': mute,
  'self_deaf': false,
  'self_mute': false,
  'self_video': false,
  'suppress': false,
  'request_to_speak_timestamp': null,
};

ShardMessage<dynamic> _msg(Map<String, dynamic> payload) => ShardMessage(
  type: 'VOICE_STATE_UPDATE',
  opCode: OpCode.dispatch,
  sequence: 1,
  payload: payload,
);

void main() {
  late FakeMarshaller marshaller;
  late EventPacket packet;
  late VoiceStates states;
  late List<(Event, Object)> events;

  void dispatch<T extends Object>({
    required Event event,
    required T payload,
    bool Function(String?)? constraint,
  }) {
    events.add((event, payload));
  }

  List<Event> names() => events.map((e) => e.$1).toList();

  setUp(() {
    marshaller = FakeMarshaller(
      entityContext: buildCtx(dataStore: MockDataStore()),
    );
    packet = CachedEventPacket(
      VoiceStateUpdateCacheListener(marshaller: marshaller),
      VoiceStateUpdatePacket(marshaller: marshaller),
    );
    states = marshaller.serializers.voiceStates;
    events = [];
  });

  test('packetType is PacketType.voiceStateUpdate', () {
    expect(packet.packetType, equals(PacketType.voiceStateUpdate));
  });

  test(
    'connect: fires connect, join and stateUpdate and keeps the state',
    () async {
      await packet.listen(_msg(_state(_channelA)), dispatch);

      expect(
        names(),
        equals([Event.voiceConnect, Event.voiceJoin, Event.voiceStateUpdate]),
      );
      final connect = events.first.$2 as VoiceConnectArgs;
      expect(connect.state.channelId!.value, equals(_channelA));
      expect(states.of(_guildId, _userId), isNotNull);
    },
  );

  test(
    'move: fires join, move, stateUpdate, leave with before/after',
    () async {
      states.update(_state(_channelA));

      await packet.listen(_msg(_state(_channelB)), dispatch);

      expect(
        names(),
        equals([
          Event.voiceJoin,
          Event.voiceMove,
          Event.voiceStateUpdate,
          Event.voiceLeave,
        ]),
      );
      final move = events[1].$2 as VoiceMoveArgs;
      expect(move.before!.channelId!.value, equals(_channelA));
      expect(move.after.channelId!.value, equals(_channelB));
      final leave = events[3].$2 as VoiceLeaveArgs;
      expect(leave.state.channelId!.value, equals(_channelA));
    },
  );

  test('move keeps the new state', () async {
    states.update(_state(_channelA));

    await packet.listen(_msg(_state(_channelB)), dispatch);

    expect(states.of(_guildId, _userId)!['channel_id'], equals(_channelB));
  });

  test('same channel update: move and stateUpdate only', () async {
    states.update(_state(_channelA));

    await packet.listen(_msg(_state(_channelA, mute: true)), dispatch);

    expect(names(), equals([Event.voiceMove, Event.voiceStateUpdate]));
    expect(states.of(_guildId, _userId)!['mute'], isTrue);
  });

  test(
    'disconnect: fires disconnect, leave, stateUpdate and forgets it',
    () async {
      states.update(_state(_channelA));

      await packet.listen(_msg(_state(null)), dispatch);

      expect(
        names(),
        equals([
          Event.voiceDisconnect,
          Event.voiceLeave,
          Event.voiceStateUpdate,
        ]),
      );
      final disconnect = events.first.$2 as VoiceDisconnectArgs;
      expect(disconnect.state.channelId!.value, equals(_channelA));
      expect(states.of(_guildId, _userId), isNull);
    },
  );

  test('disconnect without a known state only fires stateUpdate', () async {
    await packet.listen(_msg(_state(null)), dispatch);

    expect(names(), equals([Event.voiceStateUpdate]));
  });

  test('two updates received together see each other', () async {
    await Future.wait<void>([
      Future.sync(() => packet.listen(_msg(_state(_channelA)), dispatch)),
      Future.sync(() => packet.listen(_msg(_state(null)), dispatch)),
    ]);

    expect(names(), contains(Event.voiceDisconnect));
    expect(states.of(_guildId, _userId), isNull);
  });
}
