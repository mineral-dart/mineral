import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

const _followupMessage = <String, dynamic>{
  'id': '1234567890123456789',
  'type': 0,
  'content': '',
  'channel_id': '41771983423143937',
  'author': {
    'id': '222',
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
  'flags': 32832,
  'components': [],
  'webhook_id': '222',
};

void main() {
  group('InteractionPart', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late InteractionPart part;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
      part = InteractionPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    final id = Snowflake('111');

    group('waitInteraction', () {
      test('posts a deferred message callback to the callback route', () async {
        await part.waitInteraction(id, 'tok');

        expect(http.calls.single.method, equals('POST'));
        expect(
          http.calls.single.path,
          equals('/interactions/111/tok/callback'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['type'], equals(5));
      });
    });

    group('noReplyInteraction', () {
      test('posts a deferred update callback to the callback route', () async {
        await part.noReplyInteraction(id, 'tok', false);

        expect(http.calls.single.method, equals('POST'));
        expect(
          http.calls.single.path,
          equals('/interactions/111/tok/callback'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['type'], equals(6));
      });
    });

    group('webhook routes', () {
      final appId = Snowflake('222');
      final builder = MessageBuilder.text('hello');

      test('createFollowup posts the message at the top level', () async {
        final followupHttp = FakeHttpClient([
          FakeResponse<Map<String, dynamic>>(200, _followupMessage),
        ]);
        final followupStore = FakeDataStore(followupHttp);
        final followupPart = InteractionPart(FakeMarshaller(), followupStore);

        final messageId = await followupPart.createFollowup(
          appId,
          'tok',
          builder,
          true,
        );

        expect(messageId, equals(Snowflake('1234567890123456789')));

        expect(followupHttp.calls.single.method, equals('POST'));
        expect(followupHttp.calls.single.path, equals('/webhooks/222/tok'));
        final body = followupHttp.requests.single.body as Map<String, dynamic>;
        expect(body.containsKey('type'), isFalse);
        expect(body.containsKey('data'), isFalse);
        expect(body['flags'], equals(32768 + 64));
        expect(body['components'], isA<List>());
      });

      test('editInteraction patches the original message', () async {
        await part.editInteraction(appId, 'tok', builder, false);

        expect(http.calls.single.method, equals('PATCH'));
        expect(
          http.calls.single.path,
          equals('/webhooks/222/tok/messages/@original'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['flags'], equals(32768));
        expect(body['components'], isA<List>());
      });

      test('editFollowup patches the followup message', () async {
        await part.editFollowup(appId, 'tok', Snowflake('333'), builder, false);

        expect(http.calls.single.method, equals('PATCH'));
        expect(
          http.calls.single.path,
          equals('/webhooks/222/tok/messages/333'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['flags'], equals(32768));
        expect(body['components'], isA<List>());
      });

      test('deleteInteraction deletes the original message', () async {
        await part.deleteInteraction(appId, 'tok');

        expect(http.calls.single.method, equals('DELETE'));
        expect(
          http.calls.single.path,
          equals('/webhooks/222/tok/messages/@original'),
        );
      });

      test('deleteFollowup deletes the followup message', () async {
        await part.deleteFollowup(appId, 'tok', Snowflake('333'));

        expect(http.calls.single.method, equals('DELETE'));
        expect(
          http.calls.single.path,
          equals('/webhooks/222/tok/messages/333'),
        );
      });
    });
  });
}
