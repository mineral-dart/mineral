import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/message_reference_type.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/cache_key.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('MessageSerializer', () {
    late MessageSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = MessageSerializer(
        FakeMarshaller(cache: cache),
        fakeEntityContext(),
      );
    });

    Map<String, dynamic> normalizedPayload() => {
      'id': '777888999',
      'author_id': '444555666',
      'content': 'Hello world!',
      'embeds': <Map<String, dynamic>>[],
      'channel_id': '111222333',
      'guild_id': '987654321',
      'author_is_bot': false,
      'timestamp': '2024-01-15T10:30:00.000Z',
      'edited_timestamp': null,
    };

    Map<String, dynamic> rawDiscordPayload() => {
      'id': '777888999',
      'author': {'id': '444555666', 'bot': false},
      'content': 'Hello world!',
      'embeds': <Map<String, dynamic>>[],
      'channel_id': '111222333',
      'guild_id': '987654321',
      'timestamp': '2024-01-15T10:30:00.000Z',
      'edited_timestamp': null,
    };

    group('serialize()', () {
      test('maps all fields correctly', () async {
        final message = await serializer.serialize(normalizedPayload());

        expect(message, isA<Message>());
        expect(message.id, equals(Snowflake('777888999')));
        expect(message.content, equals('Hello world!'));
        expect(message.channelId, equals(Snowflake('111222333')));
        expect(message.authorId, equals(Snowflake('444555666')));
        expect(message.authorIsBot, isFalse);
        expect(message.embeds, isEmpty);
      });

      test('parses createdAt timestamp', () async {
        final message = await serializer.serialize(normalizedPayload());

        expect(message.createdAt, isA<DateTime>());
        expect(
          message.createdAt,
          equals(DateTime.parse('2024-01-15T10:30:00.000Z')),
        );
      });

      test('handles null edited_timestamp', () async {
        final message = await serializer.serialize(normalizedPayload());

        expect(message.updatedAt, isNull);
      });

      test('handles nullable guild_id', () async {
        final payload = normalizedPayload()..['guild_id'] = null;
        final message = await serializer.serialize(payload);

        expect(message, isA<Message>());
      });

      test('handles nullable author_id', () async {
        final payload = normalizedPayload()..['author_id'] = null;
        final message = await serializer.serialize(payload);

        expect(message.authorId, isNull);
      });

      test('serializes embeds when present', () async {
        final payload = normalizedPayload()
          ..['embeds'] = [
            {
              'title': 'Test',
              'description': 'desc',
              'type': null,
              'url': null,
              'timestamp': null,
              'assets': null,
              'provider': null,
              'fields': null,
              'color': null,
            },
          ];
        final message = await serializer.serialize(payload);

        expect(message.embeds, hasLength(1));
        expect(message.embeds.first.title, equals('Test'));
      });
    });

    group('deserialize()', () {
      test('produces map with expected keys', () async {
        final message = await serializer.serialize(normalizedPayload());
        final result = await serializer.deserialize(message);

        expect(result['id'], equals('777888999'));
        expect(result['content'], equals('Hello world!'));
        expect(result['channel_id'], equals('111222333'));
        expect(result['author_id'], equals('444555666'));
        expect(result['guild_id'], equals('987654321'));
        expect(result['author_is_bot'], isFalse);
      });

      test('embeds are serialized as list of maps', () async {
        final message = await serializer.serialize(normalizedPayload());
        final result = await serializer.deserialize(message);

        expect(result['embeds'], isA<List>());
      });
    });

    group('normalize()', () {
      test('writes to cache with message key', () async {
        await serializer.normalize(rawDiscordPayload());

        final expectedKey = CacheKey().message('111222333', '777888999');
        expect(cache.store.containsKey(expectedKey), isTrue);
      });

      test('extracts author_id from nested author object', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result['author_id'], equals('444555666'));
      });

      test('extracts author_is_bot from nested author object', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result['author_is_bot'], isFalse);
      });

      test('renames guild_id to guild_id', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result, containsPair('guild_id', '987654321'));
      });
    });

    group('round-trip', () {
      test('serialize then deserialize preserves key data', () async {
        final json = normalizedPayload();
        final message = await serializer.serialize(json);
        final result = await serializer.deserialize(message);

        expect(result['id'], equals(json['id']));
        expect(result['content'], equals(json['content']));
        expect(result['channel_id'], equals(json['channel_id']));
        expect(result['author_id'], equals(json['author_id']));
        expect(result['author_is_bot'], equals(json['author_is_bot']));
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wireMessage() => {
        'id': '777888999',
        'channel_id': '111222333',
        'guild_id': '987654321',
        'author': {
          'id': '444555666',
          'username': 'nelly',
          'discriminator': '0',
          'avatar': null,
          'bot': true,
        },
        'content': 'Hello world!',
        'timestamp': '2024-01-15T10:30:00.000000+00:00',
        'edited_timestamp': '2024-01-15T10:35:00.000000+00:00',
        'tts': false,
        'mention_everyone': false,
        'mentions': <dynamic>[],
        'mention_roles': <dynamic>[],
        'attachments': <dynamic>[],
        'embeds': [
          {
            'title': 'Embed title',
            'type': 'rich',
            'description': 'Embed description',
            'footer': {'text': 'foot'},
            'fields': [
              {'name': 'n', 'value': 'v', 'inline': true},
            ],
          },
        ],
        'pinned': false,
        'type': 19,
        'flags': 0,
        'message_reference': {
          'type': 0,
          'message_id': '777888000',
          'channel_id': '111222333',
          'guild_id': '987654321',
        },
      };

      test('guild message with every commonly present field', () async {
        await expectRoundTrip<Message>(serializer, wireMessage(), {
          'Message.id': (m) => expect(m.id.value, '777888999'),
          'Message.channelId': (m) => expect(m.channelId.value, '111222333'),
          'Message.guildId': (m) => expect(m.guildId.value, '987654321'),
          'Message.authorId': (m) => expect(m.authorId?.value, '444555666'),
          'Message.authorIsBot': (m) => expect(m.authorIsBot, isTrue),
          'Message.content': (m) => expect(m.content, 'Hello world!'),
          'Message.createdAt': (m) =>
              expect(m.createdAt, DateTime.utc(2024, 1, 15, 10, 30)),
          'Message.updatedAt': (m) =>
              expect(m.updatedAt, DateTime.utc(2024, 1, 15, 10, 35)),
          'Message.embeds': (m) {
            expect(m.embeds, hasLength(1));
            expect(m.embeds.single.title, 'Embed title');
            expect(m.embeds.single.assets?.footer?.text, 'foot');
            expect(m.embeds.single.fields?.single.inline, isTrue);
          },
          'Message.referenceType': (m) =>
              expect(m.referenceType, MessageReferenceType.default_),
          'Message.isForwarded': (m) => expect(m.isForwarded, isFalse),
          'Message.snapshots': (m) => expect(m.snapshots, isEmpty),
        });
      });

      test('forwarded message exposes its snapshots', () async {
        final raw = wireMessage()
          ..['content'] = ''
          ..['embeds'] = <dynamic>[]
          ..['message_reference'] = {
            'type': 1,
            'message_id': '777888000',
            'channel_id': '111222334',
          }
          ..['message_snapshots'] = [
            {
              'message': {
                'type': 0,
                'content': 'original text',
                'embeds': [
                  {'title': 'snap embed', 'type': 'rich'},
                ],
                'timestamp': '2024-01-14T08:00:00.000000+00:00',
                'edited_timestamp': null,
                'flags': 0,
              },
            },
          ];

        await expectRoundTrip<Message>(serializer, raw, {
          'Message.isForwarded': (m) => expect(m.isForwarded, isTrue),
          'Message.snapshots': (m) {
            expect(m.snapshots, hasLength(1));
            expect(m.snapshots.single.content, 'original text');
            expect(m.snapshots.single.embeds.single.title, 'snap embed');
            expect(m.snapshots.single.timestamp, DateTime.utc(2024, 1, 14, 8));
          },
        });
      });

      test('DM message omits guild_id and edited_timestamp', () async {
        final raw = wireMessage()
          ..remove('guild_id')
          ..['edited_timestamp'] = null
          ..remove('message_reference');

        await expectRoundTrip<Message>(serializer, raw, {
          'Message.updatedAt': (m) => expect(m.updatedAt, isNull),
          'Message.referenceType': (m) => expect(m.referenceType, isNull),
          'Message.snapshots': (m) => expect(m.snapshots, isEmpty),
          'Message.content': (m) => expect(m.content, 'Hello world!'),
        });
      });

      test('optional message fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireMessage(), {
          'guild_id',
          'edited_timestamp',
          'message_reference',
          'message_snapshots',
          'mentions',
          'mention_roles',
          'attachments',
          'flags',
        });
      });

      test('absent embeds array is accepted', () async {
        final raw = wireMessage()..remove('embeds');

        await expectRoundTrip<Message>(serializer, raw, {
          'Message.embeds': (m) => expect(m.embeds, isEmpty),
        });
      });

      test('author absent (webhook-less partial update)', () async {
        final raw = wireMessage()..remove('author');

        await expectRoundTrip<Message>(serializer, raw, {
          'Message.authorId': (m) => expect(m.authorId, isNull),
          'Message.authorIsBot': (m) => expect(m.authorIsBot, isFalse),
        });
      });
    });
  });
}
