import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/webhook_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('message embeds', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late FakeMarshaller marshaller;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      marshaller = FakeMarshaller();
      restoreIoc = createTestIoc(
        dataStore: dataStore,
        marshaller: marshaller,
      ).restore;
    });

    tearDown(() => restoreIoc());

    MessageBuilder embedBuilder() => MessageBuilder()
      ..addEmbed(
        MessageEmbedBuilder()
          ..setTitle('Hello')
          ..setDescription('World')
          ..addField(name: 'a', value: 'b'),
      );

    Map<String, dynamic> lastBody() =>
        http.requests.last.body as Map<String, dynamic>;

    void expectEmbedOnly(Map<String, dynamic> body) {
      expect(body.containsKey('components'), isFalse);
      expect(body.containsKey('flags'), isFalse);
      final embeds = body['embeds'] as List;
      expect(embeds, hasLength(1));
      final embed = embeds.single as Map<String, dynamic>;
      expect(embed['title'], equals('Hello'));
      expect(embed['description'], equals('World'));
      expect(embed['fields'], hasLength(1));
    }

    Future<void> swallow(Future<Object?> future) =>
        future.then((_) {}, onError: (_) {});

    group('MessagePart', () {
      test('send serializes embeds without the V2 flag', () async {
        final part = MessagePart(marshaller, dataStore);
        await swallow(part.send<Message>(null, '1', embedBuilder()));
        expectEmbedOnly(lastBody());
      });

      test('send keeps the V2 flag for component messages', () async {
        final part = MessagePart(marshaller, dataStore);
        await swallow(part.send<Message>(null, '1', MessageBuilder.text('hi')));
        final body = lastBody();
        expect(body['flags'], equals(MessageFlagType.isComponentV2.value));
        expect(body.containsKey('embeds'), isFalse);
        expect(body['components'], hasLength(1));
      });

      test('reply serializes embeds', () async {
        final part = MessagePart(marshaller, dataStore);
        await swallow(
          part.reply<Channel, Message>(
            Snowflake('2'),
            Snowflake('1'),
            embedBuilder(),
          ),
        );
        final body = lastBody();
        expectEmbedOnly({...body}..remove('message_reference'));
        expect(body['message_reference'], isNotNull);
      });

      test('update serializes embeds', () async {
        final part = MessagePart(marshaller, dataStore);
        await swallow(
          part.update<Message>(
            id: '2',
            channelId: '1',
            builder: embedBuilder(),
          ),
        );
        expectEmbedOnly(lastBody());
      });

      test('throws when embeds and components are combined', () async {
        final part = MessagePart(marshaller, dataStore);
        final builder = embedBuilder()..addText('hi');
        await expectLater(
          part.send<Message>(null, '1', builder),
          throwsA(isA<StateError>()),
        );
        expect(http.requests, isEmpty);
      });
    });

    group('InteractionPart', () {
      late InteractionPart part;
      setUp(() => part = InteractionPart(marshaller, dataStore));

      test('replyInteraction sends embeds in the callback data', () async {
        await part.replyInteraction(
          Snowflake('1'),
          'tok',
          embedBuilder(),
          true,
        );
        final data = lastBody()['data'] as Map<String, dynamic>;
        expect(data['flags'], equals(MessageFlagType.ephemeral.value));
        expect(data.containsKey('components'), isFalse);
        expect(data['embeds'], hasLength(1));
      });

      test('editInteraction sends embeds', () async {
        await part.editInteraction(
          Snowflake('1'),
          'tok',
          embedBuilder(),
          false,
        );
        expectEmbedOnly(lastBody());
      });

      test('createFollowup sends embeds', () async {
        await part.createFollowup(Snowflake('1'), 'tok', embedBuilder(), false);
        final data = lastBody()['data'] as Map<String, dynamic>;
        expectEmbedOnly(data);
      });

      test('editFollowup sends embeds', () async {
        await part.editFollowup(
          Snowflake('1'),
          'tok',
          Snowflake('2'),
          embedBuilder(),
          false,
        );
        expectEmbedOnly(lastBody());
      });
    });

    group('WebhookPart', () {
      late WebhookPart part;
      setUp(() => part = WebhookPart(marshaller, dataStore));

      test('execute sends embeds', () async {
        await part.execute(
          id: '1',
          token: 'tok',
          builder: embedBuilder(),
          wait: false,
        );
        expectEmbedOnly(lastBody());
      });

      test('editMessage sends embeds', () async {
        await part.editMessage(
          id: '1',
          token: 'tok',
          messageId: '2',
          builder: embedBuilder(),
        );
        expectEmbedOnly(lastBody());
      });
    });
  });
}
