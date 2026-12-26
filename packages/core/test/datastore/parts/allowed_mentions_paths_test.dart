import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/webhook_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

const _message = <String, dynamic>{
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
  'flags': 32768,
  'components': [],
};

const _expected = {
  'parse': ['everyone'],
  'users': ['140245257416736768'],
  'replied_user': true,
};

void main() {
  group('allowed_mentions on outgoing paths', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late void Function() restoreIoc;

    MessageBuilder withMentions() =>
        MessageBuilder.text('<@140245257416736768>')
          ..allowedMentions = AllowedMentions(
            parse: {AllowedMentionType.everyone},
            users: [Snowflake('140245257416736768')],
            repliedUser: true,
          );

    MessageBuilder withoutMentions() =>
        MessageBuilder.text('<@140245257416736768>');

    setUp(() {
      http = FakeHttpClient([
        FakeResponse<Map<String, dynamic>>(200, _message),
      ]);
      dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
    });

    tearDown(() => restoreIoc());

    Map<String, dynamic> body() =>
        http.requests.single.body as Map<String, dynamic>;

    final appId = Snowflake('222');

    group('MessagePart', () {
      MessagePart part() => MessagePart(FakeMarshaller(), dataStore);

      test('send', () async {
        await part().send<Message>(null, '41771983423143937', withMentions());

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('send omits the key when unset', () async {
        await part().send<Message>(
          null,
          '41771983423143937',
          withoutMentions(),
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });

      test('update', () async {
        await part().update<Message>(
          id: '1234567890123456789',
          channelId: '41771983423143937',
          builder: withMentions(),
        );

        expect(http.calls.single.method, equals('PATCH'));
        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('update omits the key when unset', () async {
        await part().update<Message>(
          id: '1234567890123456789',
          channelId: '41771983423143937',
          builder: withoutMentions(),
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });

      test('reply', () async {
        await part().reply<Channel, Message>(
          Snowflake('1234567890123456789'),
          Snowflake('41771983423143937'),
          withMentions(),
        );

        expect(body()['allowed_mentions'], equals(_expected));
        expect(body()['message_reference'], isNotNull);
      });

      test('reply omits the key when unset', () async {
        await part().reply<Channel, Message>(
          Snowflake('1234567890123456789'),
          Snowflake('41771983423143937'),
          withoutMentions(),
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });
    });

    group('WebhookPart', () {
      WebhookPart part() => WebhookPart(FakeMarshaller(), dataStore);

      test('execute', () async {
        await part().execute(
          id: '111111111111111111',
          token: 'tok',
          builder: withMentions(),
        );

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('execute omits the key when unset', () async {
        await part().execute(
          id: '111111111111111111',
          token: 'tok',
          builder: withoutMentions(),
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });

      test('editMessage', () async {
        await part().editMessage(
          id: '111111111111111111',
          token: 'tok',
          messageId: '1234567890123456789',
          builder: withMentions(),
        );

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('editMessage omits the key when unset', () async {
        await part().editMessage(
          id: '111111111111111111',
          token: 'tok',
          messageId: '1234567890123456789',
          builder: withoutMentions(),
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });
    });

    group('InteractionPart', () {
      InteractionPart part() => InteractionPart(FakeMarshaller(), dataStore);

      test('replyInteraction nests the key inside data', () async {
        await part().replyInteraction(appId, 'tok', withMentions(), false);

        expect(body().containsKey('allowed_mentions'), isFalse);
        expect(
          (body()['data'] as Map<String, dynamic>)['allowed_mentions'],
          equals(_expected),
        );
      });

      test('replyInteraction omits the key when unset', () async {
        await part().replyInteraction(appId, 'tok', withoutMentions(), false);

        expect(
          (body()['data'] as Map<String, dynamic>).containsKey(
            'allowed_mentions',
          ),
          isFalse,
        );
      });

      test('editInteraction', () async {
        await part().editInteraction(appId, 'tok', withMentions(), false);

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('editInteraction omits the key when unset', () async {
        await part().editInteraction(appId, 'tok', withoutMentions(), false);

        expect(body().containsKey('allowed_mentions'), isFalse);
      });

      test('createFollowup', () async {
        await part().createFollowup(appId, 'tok', withMentions(), false);

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('createFollowup omits the key when unset', () async {
        await part().createFollowup(appId, 'tok', withoutMentions(), false);

        expect(body().containsKey('allowed_mentions'), isFalse);
      });

      test('editFollowup', () async {
        await part().editFollowup(
          appId,
          'tok',
          Snowflake('333'),
          withMentions(),
          false,
        );

        expect(body()['allowed_mentions'], equals(_expected));
      });

      test('editFollowup omits the key when unset', () async {
        await part().editFollowup(
          appId,
          'tok',
          Snowflake('333'),
          withoutMentions(),
          false,
        );

        expect(body().containsKey('allowed_mentions'), isFalse);
      });
    });

    group('client default', () {
      const none = AllowedMentions.none();
      const expectedNone = {'parse': <String>[], 'replied_user': false};
      const channelId = '41771983423143937';
      const messageId = '1234567890123456789';

      final sends = <String, Future<void> Function(MessageBuilder)>{
        'MessagePart.send': (builder) => MessagePart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).send<Message>(null, channelId, builder),
        'MessagePart.update': (builder) =>
            MessagePart(
              FakeMarshaller(),
              dataStore,
              allowedMentions: none,
            ).update<Message>(
              id: messageId,
              channelId: channelId,
              builder: builder,
            ),
        'MessagePart.reply': (builder) =>
            MessagePart(
              FakeMarshaller(),
              dataStore,
              allowedMentions: none,
            ).reply<Channel, Message>(
              Snowflake(messageId),
              Snowflake(channelId),
              builder,
            ),
        'WebhookPart.execute': (builder) => WebhookPart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).execute(id: '111', token: 'tok', builder: builder),
        'WebhookPart.editMessage': (builder) =>
            WebhookPart(
              FakeMarshaller(),
              dataStore,
              allowedMentions: none,
            ).editMessage(
              id: '111',
              token: 'tok',
              messageId: messageId,
              builder: builder,
            ),
        'InteractionPart.replyInteraction': (builder) => InteractionPart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).replyInteraction(appId, 'tok', builder, false),
        'InteractionPart.editInteraction': (builder) => InteractionPart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).editInteraction(appId, 'tok', builder, false),
        'InteractionPart.createFollowup': (builder) => InteractionPart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).createFollowup(appId, 'tok', builder, false),
        'InteractionPart.editFollowup': (builder) => InteractionPart(
          FakeMarshaller(),
          dataStore,
          allowedMentions: none,
        ).editFollowup(appId, 'tok', Snowflake('333'), builder, false),
      };

      Object? sentMentions() =>
          ((body()['data'] as Map<String, dynamic>?) ??
          body())['allowed_mentions'];

      for (final MapEntry(key: name, value: send) in sends.entries) {
        test('$name uses it when the builder has none', () async {
          await send(withoutMentions());

          expect(sentMentions(), equals(expectedNone));
        });

        test('$name keeps the mentions of the builder', () async {
          await send(withMentions());

          expect(sentMentions(), equals(_expected));
        });
      }
    });
  });
}
