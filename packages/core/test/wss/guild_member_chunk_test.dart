import 'dart:async';

import 'package:mineral/events.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_member_chunk_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';
import '../packets/helpers/packet_test_helpers.dart';

const _guildId = '123456789012345678';

ShardMessage<dynamic> _msg(Map<String, dynamic> payload) => ShardMessage(
  type: 'GUILD_MEMBERS_CHUNK',
  opCode: OpCode.dispatch,
  sequence: 1,
  payload: payload,
);

void main() {
  late FakeWebsocketOrchestrator wss;
  late GuildMemberChunkPacket packet;
  late int dispatched;

  void dispatch<T extends Object>({
    required Event event,
    required T payload,
    bool Function(String?)? constraint,
  }) {
    dispatched++;
  }

  setUp(() {
    wss = FakeWebsocketOrchestrator();
    dispatched = 0;
    final dataStore = MockDataStore();
    final ctx = buildCtx(dataStore: dataStore, wss: wss);
    when(
      () => dataStore.guild,
    ).thenReturn(FakeGuildPart(buildMinimalGuild(_guildId, ctx)));
    packet = GuildMemberChunkPacket(
      marshaller: FakeMarshaller(
        cache: FakeCacheProvider(),
        entityContext: ctx,
      ),
      dataStore: dataStore,
      wss: wss,
    );
  });

  test(
    'a chunk without nonce nor presences dispatches without throwing',
    () async {
      await packet.listen(
        _msg({'guild_id': _guildId, 'members': <dynamic>[]}),
        dispatch,
      );

      expect(dispatched, equals(1));
    },
  );

  test('a chunk without presences resolves the members request', () async {
    final completer = Completer<dynamic>();
    wss.addToRequestQueue((
      uid: 'abc',
      targetKeys: ['members', 'presences'],
      completer: completer,
    ));

    await packet.listen(
      _msg({'guild_id': _guildId, 'members': <dynamic>[], 'nonce': 'abc'}),
      dispatch,
    );

    expect(await completer.future, containsPair('presences', isEmpty));
  });
}
