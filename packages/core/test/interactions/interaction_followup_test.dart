import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_response.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/ioc_test_helper.dart';
import '../helpers/mocks.dart';

const _botId = '222222222222222222';
const _interactionId = '111111111111111111';
const _followupId = '1234567890123456789';

const _followupMessage = <String, dynamic>{
  'id': _followupId,
  'type': 0,
  'content': '',
  'channel_id': '41771983423143937',
  'author': {
    'id': _botId,
    'username': 'TestBot',
    'discriminator': '0',
    'avatar': null,
    'bot': true,
  },
  'attachments': [],
  'embeds': [],
  'mentions': [],
  'mention_roles': [],
  'pinned': false,
  'mention_everyone': false,
  'tts': false,
  'timestamp': '2026-12-21T10:00:00.000000+00:00',
  'edited_timestamp': null,
  'flags': 32768,
  'components': [],
  'webhook_id': _botId,
};

Bot _buildBot() => Bot.fromJson({
  'user': {
    'id': _botId,
    'username': 'TestBot',
    'discriminator': '0000',
    'mfa_enabled': false,
    'global_name': null,
    'flags': 0,
    'avatar': null,
  },
  'v': 10,
  'session_type': 'normal',
  'private_channels': [],
  'presences': [],
  'guilds': [],
  'application': {'id': _botId, 'flags': 0},
}, wss: FakeWebsocketOrchestrator());

void main() {
  group('Interaction followups', () {
    late FakeHttpClient http;
    late Interaction interaction;
    late void Function() restoreIoc;
    final builder = MessageBuilder.text('hello');

    setUp(() {
      http = FakeHttpClient([
        FakeResponse<Map<String, dynamic>>(200, _followupMessage),
      ]);
      final fakeStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: fakeStore).restore;
      final dataStore = MockDataStore();
      when(() => dataStore.requestBucket).thenReturn(fakeStore.requestBucket);
      when(
        () => dataStore.interaction,
      ).thenReturn(InteractionPart(FakeMarshaller(), fakeStore));
      final runtimeState = RuntimeState()..bot = _buildBot();
      interaction = Interaction(
        'tok',
        Snowflake(_interactionId),
        datastore: dataStore,
        runtimeState: runtimeState,
      );
    });

    tearDown(() => restoreIoc());

    test('update replaces the message of the component', () async {
      await interaction.update(builder: builder);

      expect(http.calls.single, (
        method: 'POST',
        path: '/interactions/$_interactionId/tok/callback',
      ));
      final body = http.requests.single.body as Map<String, dynamic>;
      expect(body['type'], 7);
      expect((body['data'] as Map)['flags'], 32768);
      expect((body['data'] as Map)['components'], isNotEmpty);
    });

    test('wait defers an ephemeral reply by default', () async {
      await interaction.wait();

      expect(http.requests.single.body, {
        'type': 5,
        'data': {'flags': 64},
      });
    });

    test('wait(ephemeral: false) defers a public reply', () async {
      await interaction.wait(ephemeral: false);

      expect(http.requests.single.body, {
        'type': 5,
        'data': <String, dynamic>{},
      });
    });

    test('editFollowup targets the message created by followup', () async {
      await interaction.followup(builder: builder);
      await interaction.editFollowup(builder: builder);

      expect(http.calls[1].method, equals('PATCH'));
      expect(
        http.calls[1].path,
        equals('/webhooks/$_botId/tok/messages/$_followupId'),
      );
    });

    test('deleteFollowup targets the message created by followup', () async {
      await interaction.followup(builder: builder);
      await interaction.deleteFollowup();

      expect(http.calls[1].method, equals('DELETE'));
      expect(
        http.calls[1].path,
        equals('/webhooks/$_botId/tok/messages/$_followupId'),
      );
    });

    test('editFollowup without a followup throws a StateError', () async {
      expect(
        () => interaction.editFollowup(builder: builder),
        throwsA(isA<StateError>()),
      );
      expect(http.calls, isEmpty);
    });

    test('deleteFollowup without a followup throws a StateError', () async {
      expect(() => interaction.deleteFollowup(), throwsA(isA<StateError>()));
      expect(http.calls, isEmpty);
    });
  });
}
