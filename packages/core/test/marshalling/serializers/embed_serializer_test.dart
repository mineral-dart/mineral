import 'package:mineral/src/api/common/embed/message_embed.dart';
import 'package:mineral/src/api/common/embed/message_embed_type.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/embed_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('EmbedSerializer', () {
    late EmbedSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = EmbedSerializer(FakeMarshaller(cache: cache));
    });

    Map<String, dynamic> fullPayload() => {
      'id': 'msg_123',
      'title': 'Test Embed',
      'description': 'A test description',
      'type': 'rich',
      'url': 'https://example.com',
      'timestamp': '2024-01-15T10:30:00.000Z',
      'assets': null,
      'provider': null,
      'fields': [
        {'name': 'Field 1', 'value': 'Value 1', 'inline': false},
      ],
      'color': 16711680,
    };

    Map<String, dynamic> minimalPayload() => {
      'id': 'msg_456',
      'title': null,
      'description': null,
      'type': null,
      'url': null,
      'timestamp': null,
      'assets': null,
      'provider': null,
      'fields': null,
      'color': null,
    };

    group('serialize()', () {
      test('maps all fields when present', () {
        final embed = serializer.serialize(fullPayload());

        expect(embed, isA<MessageEmbed>());
        expect(embed.title, equals('Test Embed'));
        expect(embed.description, equals('A test description'));
        expect(embed.type, equals(MessageEmbedType.rich));
        expect(embed.url, equals('https://example.com'));
        expect(embed.timestamp, isA<DateTime>());
        expect(embed.color!.toInt(), equals(16711680));
      });

      test('parses fields list', () {
        final embed = serializer.serialize(fullPayload());

        expect(embed.fields, isNotNull);
        expect(embed.fields, hasLength(1));
        expect(embed.fields!.first.name, equals('Field 1'));
        expect(embed.fields!.first.value, equals('Value 1'));
        expect(embed.fields!.first.inline, isFalse);
      });

      test('handles all null optional fields', () {
        final embed = serializer.serialize(minimalPayload());

        expect(embed.title, isNull);
        expect(embed.description, isNull);
        expect(embed.type, isNull);
        expect(embed.url, isNull);
        expect(embed.timestamp, isNull);
        expect(embed.assets, isNull);
        expect(embed.provider, isNull);
        expect(embed.fields, isNull);
        expect(embed.color, isNull);
      });
    });

    group('deserialize()', () {
      test('produces map with expected keys for full embed', () {
        final embed = serializer.serialize(fullPayload());
        final result = serializer.deserialize(embed);

        expect(result['title'], equals('Test Embed'));
        expect(result['description'], equals('A test description'));
        expect(result['url'], equals('https://example.com'));
        expect(result['color'], equals(16711680));
      });

      test('fields are serialized as list of maps', () {
        final embed = serializer.serialize(fullPayload());
        final result = serializer.deserialize(embed);

        expect(result['fields'], isA<List>());
        expect(result['fields'], hasLength(1));
      });

      test('null fields produce null values in map', () {
        final embed = serializer.serialize(minimalPayload());
        final result = serializer.deserialize(embed);

        expect(result['title'], isNull);
        expect(result['description'], isNull);
        expect(result['url'], isNull);
        expect(result['color'], isNull);
      });
    });

    group('round-trip', () {
      test('serialize then deserialize preserves key data', () {
        final json = fullPayload();
        final embed = serializer.serialize(json);
        final result = serializer.deserialize(embed);

        expect(result['title'], equals(json['title']));
        expect(result['description'], equals(json['description']));
        expect(result['url'], equals(json['url']));
        expect(result['color'], equals(json['color']));
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wireEmbed() => {
        'title': 'Release notes',
        'type': 'rich',
        'description': 'What changed',
        'url': 'https://example.com/release',
        'timestamp': '2024-01-15T10:30:00.000000+00:00',
        'color': 16711680,
        'footer': {
          'text': 'footer text',
          'icon_url': 'https://cdn.example.com/f.png',
          'proxy_icon_url': 'https://proxy.example.com/f.png',
        },
        'image': {
          'url': 'https://cdn.example.com/i.png',
          'proxy_url': 'https://proxy.example.com/i.png',
          'height': 100,
          'width': 200,
        },
        'thumbnail': {
          'url': 'https://cdn.example.com/t.png',
          'proxy_url': 'https://proxy.example.com/t.png',
          'height': 10,
          'width': 20,
        },
        'video': {
          'url': 'https://cdn.example.com/v.mp4',
          'proxy_url': 'https://proxy.example.com/v.mp4',
          'height': 30,
          'width': 40,
        },
        'provider': {'name': 'Example', 'url': 'https://example.com'},
        'author': {
          'name': 'Nelly',
          'url': 'https://example.com/nelly',
          'icon_url': 'https://cdn.example.com/a.png',
          'proxy_icon_url': 'https://proxy.example.com/a.png',
        },
        'fields': [
          {'name': 'Field 1', 'value': 'Value 1', 'inline': true},
          {'name': 'Field 2', 'value': 'Value 2', 'inline': false},
        ],
      };

      test('every commonly present field survives', () async {
        await expectRoundTrip<MessageEmbed>(serializer, wireEmbed(), {
          'MessageEmbed.title': (e) => expect(e.title, 'Release notes'),
          'MessageEmbed.type': (e) => expect(e.type, MessageEmbedType.rich),
          'MessageEmbed.description': (e) =>
              expect(e.description, 'What changed'),
          'MessageEmbed.url': (e) =>
              expect(e.url, 'https://example.com/release'),
          'MessageEmbed.timestamp': (e) =>
              expect(e.timestamp, DateTime.utc(2024, 1, 15, 10, 30)),
          'MessageEmbed.color': (e) => expect(e.color?.toInt(), 16711680),
          'MessageEmbed.assets.footer': (e) {
            expect(e.assets?.footer?.text, 'footer text');
            expect(e.assets?.footer?.iconUrl, 'https://cdn.example.com/f.png');
          },
          'MessageEmbed.assets.image': (e) {
            expect(e.assets?.image?.url, 'https://cdn.example.com/i.png');
            expect(e.assets?.image?.width, 200);
            expect(e.assets?.image?.height, 100);
          },
          'MessageEmbed.assets.thumbnail': (e) =>
              expect(e.assets?.thumbnail?.url, 'https://cdn.example.com/t.png'),
          'MessageEmbed.assets.video': (e) =>
              expect(e.assets?.video?.url, 'https://cdn.example.com/v.mp4'),
          'MessageEmbed.assets.author': (e) =>
              expect(e.assets?.author?.name, 'Nelly'),
          'MessageEmbed.provider': (e) {
            expect(e.provider?.name, 'Example');
            expect(e.provider?.url, 'https://example.com');
          },
          'MessageEmbed.fields': (e) {
            expect(e.fields, hasLength(2));
            expect(e.fields![0].name, 'Field 1');
            expect(e.fields![0].value, 'Value 1');
            expect(e.fields![0].inline, isTrue);
            expect(e.fields![1].inline, isFalse);
          },
        });
      });

      test('serialize reads the raw wire embed a message carries', () {
        final embed = serializer.serialize(wireEmbed());

        expect(embed.assets?.footer?.text, 'footer text');
        expect(embed.assets?.image?.url, 'https://cdn.example.com/i.png');
      });

      test('optional embed fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireEmbed(), {
          'title',
          'type',
          'description',
          'url',
          'timestamp',
          'color',
          'footer',
          'image',
          'thumbnail',
          'video',
          'provider',
          'author',
          'fields',
        });
      });

      test('absent optionals produce null accessors', () async {
        await expectRoundTrip<MessageEmbed>(
          serializer,
          {'title': 'only'},
          {
            'MessageEmbed.title': (e) => expect(e.title, 'only'),
            'MessageEmbed.assets': (e) => expect(e.assets, isNull),
            'MessageEmbed.fields': (e) => expect(e.fields, isNull),
            'MessageEmbed.color': (e) => expect(e.color, isNull),
          },
        );
      });

      test('field without inline defaults to not inline', () async {
        final raw = wireEmbed()
          ..['fields'] = [
            {'name': 'Field 1', 'value': 'Value 1'},
          ];

        await expectRoundTrip<MessageEmbed>(serializer, raw, {
          'MessageEmbed.fields': (e) => expect(e.fields!.single.inline, false),
        });
      });
    });
  });
}
