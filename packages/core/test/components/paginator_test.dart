import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/button_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_entity_context.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';
import '../helpers/raw_payloads.dart';

DataStoreContract _dataStore(HttpClientContract http) {
  final dataStore = MockDataStore();
  when(
    () => dataStore.interaction,
  ).thenReturn(InteractionPart(FakeMarshaller(), FakeDataStore(http)));
  return dataStore;
}

Bot _bot() => Bot.fromJson({
  'user': {...rawUser('11'), 'mfa_enabled': false, 'flags': 0},
  'v': 10,
  'session_type': 'normal',
  'private_channels': <dynamic>[],
  'presences': <dynamic>[],
  'guilds': <dynamic>[],
  'application': {'id': '11', 'flags': 0},
}, wss: FakeWebsocketOrchestrator());

final class _Numbers extends Paginator {
  final int pages;
  final List<PageRequest> requests = [];

  _Numbers([this.pages = 3]);

  @override
  String get name => 'numbers';

  @override
  PaginatedMessage load(PageRequest request) {
    requests.add(request);
    return PaginatedMessage(
      MessageBuilder.text('page ${request.page}'),
      hasNext: request.page < pages - 1,
    );
  }
}

final class _NoDispatch implements InteractiveComponentManagerContract {
  @override
  dynamic noSuchMethod(Invocation invocation) => fail('no dispatch expected');
}

List<Map<String, dynamic>> _buttons(List<dynamic> components) =>
    ((components.last as Map<String, dynamic>)['components'] as List).cast();

List<dynamic> _sent(FakeHttpClient http, int index) =>
    ((http.requests[index].body as Map<String, dynamic>)['data']
            as Map<String, dynamic>)['components']
        as List;

Map<String, dynamic> _click(String customId, {String user = '3'}) => {
  'id': '77',
  'application_id': '11',
  'token': 'click',
  'version': 1,
  'type': InteractionType.messageComponent.value,
  'channel_id': '12',
  'user': rawUser(user),
  'message': {'id': '13', 'channel_id': '12', 'components': <dynamic>[]},
  'data': {'component_type': 2, 'custom_id': customId},
};

void main() {
  group('Paginator', () {
    late FakeHttpClient http;
    late InteractiveComponentManager manager;

    Future<void> click(String customId, {String user = '3'}) =>
        manager.dispatch(customId, [
          PrivateButtonContext(
            ctx: fakeEntityContext(dataStore: _dataStore(http)),
            id: Snowflake('77'),
            applicationId: Snowflake('11'),
            token: 'click',
            version: 1,
            customId: customId,
            authorId: Snowflake(user),
            channelId: Snowflake('12'),
            messageId: Snowflake('13'),
            details: InteractionDetails(_click(customId, user: user)),
          ),
        ]);

    setUp(() {
      http = FakeHttpClient();
      manager = InteractiveComponentManager(logger: FakeLogger());
    });

    test('the first page cannot go back', () async {
      final message = await _Numbers().open();
      final [previous, next] = _buttons(message.build());

      expect(previous['disabled'], isTrue);
      expect(next['disabled'], isNot(isTrue));
      expect(previous['custom_id'], isNot(next['custom_id']));
    });

    test('a list of one page has no button', () async {
      final message = await _Numbers(1).open();

      expect(message.build(), hasLength(1));
    });

    test('a click replaces the message with the next page', () async {
      final opened = await _Numbers().open(
        ownerId: Snowflake('3'),
        argument: '42',
      );
      final next = _buttons(opened.build()).last['custom_id'] as String;

      final registered = _Numbers();
      manager.register(registered);
      await click(next);

      expect(registered.requests.single.page, 1);
      expect(registered.requests.single.argument, '42');
      expect((http.requests.single.body as Map)['type'], 7);
      expect('${_sent(http, 0).first}', contains('page 1'));

      await click(_buttons(_sent(http, 0)).last['custom_id'] as String);
      expect(registered.requests.last.page, 2);
      expect(_buttons(_sent(http, 1)).last['disabled'], isTrue);
    });

    test('refuses someone who did not open the list', () async {
      final opened = await _Numbers().open(ownerId: Snowflake('3'));
      final registered = _Numbers();
      manager.register(registered);

      await click(
        _buttons(opened.build()).last['custom_id'] as String,
        user: '4',
      );

      expect(registered.requests, isEmpty);
      expect((http.requests.single.body as Map)['type'], 4);
    });

    test('a list without an owner is open to everyone', () async {
      final opened = await _Numbers().open();
      final registered = _Numbers();
      manager.register(registered);

      await click(
        _buttons(opened.build()).last['custom_id'] as String,
        user: '4',
      );

      expect(registered.requests.single.page, 1);
      expect(registered.requests.single.argument, isNull);
    });
  });

  group('confirm', () {
    late FakeHttpClient http;
    late RuntimeState runtimeState;
    late Interaction interaction;

    setUp(() {
      http = FakeHttpClient();
      runtimeState = RuntimeState()..bot = _bot();
      interaction = Interaction(
        'tok',
        Snowflake('10'),
        datastore: _dataStore(http),
        runtimeState: runtimeState,
      );
    });

    Future<bool> ask({Duration timeout = const Duration(minutes: 1)}) =>
        interaction.confirm(
          builder: MessageBuilder.text('Sure?'),
          timeout: timeout,
        );

    Future<bool> answer(int button) async {
      final result = ask();
      await pumpEventQueue();
      final customId = _buttons(_sent(http, 0))[button]['custom_id'] as String;
      expect(runtimeState.confirmations.resolve(_click(customId)), isTrue);
      expect(
        runtimeState.confirmations.resolve(_click(customId)),
        isFalse,
        reason: 'a second click finds nothing to answer',
      );
      return result;
    }

    test('returns true on the first button and removes the buttons', () async {
      expect(await answer(0), isTrue);

      expect(http.calls.last.path, endsWith('/interactions/77/click/callback'));
      expect((http.requests.last.body as Map)['type'], 7);
      expect(_sent(http, 1), hasLength(1));
    });

    test('returns false on the second button', () async {
      expect(await answer(1), isFalse);
    });

    test('returns false without a click, and removes the buttons', () async {
      expect(await ask(timeout: const Duration(milliseconds: 10)), isFalse);

      expect(http.calls.last.method, 'PATCH');
      expect(http.calls.last.path, endsWith('/tok/messages/@original'));
      expect(
        (http.requests.last.body as Map<String, dynamic>)['components'],
        hasLength(1),
      );
    });

    test('ignores a question the user already dismissed', () async {
      http = FakeHttpClient([200, 404]);
      interaction = Interaction(
        'tok',
        Snowflake('10'),
        datastore: _dataStore(http),
        runtimeState: runtimeState,
      );

      expect(await ask(timeout: const Duration(milliseconds: 10)), isFalse);
      expect(http.calls, hasLength(2));
    });

    test('refuses a timeout longer than the token of Discord', () {
      expect(ask(timeout: const Duration(minutes: 15)), throwsArgumentError);
      expect(http.calls, isEmpty);
    });

    test('the click does not reach the components of the bot', () async {
      final result = ask();
      await pumpEventQueue();
      final manager = _NoDispatch();

      await ButtonInteractionCreatePacket(
        logger: FakeLogger(),
        marshaller: FakeMarshaller(),
        dataStore: _dataStore(http),
        interactiveComponent: manager,
        ctx: fakeEntityContext(runtimeState: runtimeState),
      ).listen(
        ShardMessage(
          type: 'INTERACTION_CREATE',
          opCode: OpCode.dispatch,
          sequence: 1,
          payload: _click(
            _buttons(_sent(http, 0)).first['custom_id'] as String,
          ),
        ),
        <T extends Object>({required event, required payload, constraint}) =>
            fail('no event expected'),
      );

      expect(await result, isTrue);
    });

    test('leaves the other buttons alone', () {
      expect(runtimeState.confirmations.resolve(_click('close')), isFalse);
    });
  });
}
