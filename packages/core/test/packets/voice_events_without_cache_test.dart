import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import 'helpers/packet_harness.dart';

const _guild = '100000000000000001';
const _channel = '100000000000000002';
const _user = '100000000000000003';

Map<String, dynamic> _state(String? channelId, {bool selfMute = false}) => {
  'guild_id': _guild,
  'channel_id': channelId,
  'user_id': _user,
  'session_id': 'session',
  'deaf': false,
  'mute': false,
  'self_deaf': false,
  'self_mute': selfMute,
  'self_video': false,
  'suppress': false,
  'request_to_speak_timestamp': null,
};

void main() {
  late PacketHarness bot;
  late List<Event> events;

  setUp(() {
    bot = PacketHarness();
    events = [];
  });

  void listen(Event event) => bot.on(event, (Object _) => events.add(event));

  Future<void> send(Map<String, dynamic> state) =>
      bot.send(PacketType.voiceStateUpdate, state);

  test('a member connects once and disconnects once', () async {
    listen(Event.voiceConnect);
    listen(Event.voiceDisconnect);

    await send(_state(_channel));
    await send(_state(_channel, selfMute: true));
    await send(_state(null));

    expect(events, [Event.voiceConnect, Event.voiceDisconnect]);
    expect(bot.logger.errors, isEmpty);
  });

  test('a state received before any handler is known', () async {
    await send(_state(_channel));
    listen(Event.voiceConnect);
    listen(Event.voiceDisconnect);
    await send(_state(null));

    expect(events, [Event.voiceDisconnect]);
  });

  test('a guild the bot left is forgotten', () async {
    await send(_state(_channel));
    await bot.send(PacketType.guildDelete, {'id': _guild});

    expect(bot.marshaller.serializers.voiceStates.of(_guild, _user), isNull);
  });

  test('nothing is written in the cache', () async {
    final cache = FakeCacheProvider();
    bot = PacketHarness(cache: cache);

    await send(_state(_channel));

    expect(cache.store, isEmpty);
    expect(bot.marshaller.serializers.voiceStates.of(_guild, _user), isNotNull);
  });
}
