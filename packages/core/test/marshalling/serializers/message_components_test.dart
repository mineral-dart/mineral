import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

const _absent = Object();

void main() {
  group('Message components', () {
    late MessageSerializer serializer;

    setUp(() {
      serializer = MessageSerializer(
        FakeMarshaller(cache: FakeCacheProvider()),
        fakeEntityContext(),
      );
    });

    List<Map<String, dynamic>> rawComponents() => [
      {
        'type': 17,
        'id': 1,
        'accent_color': 16711680,
        'components': [
          {'type': 10, 'id': 2, 'content': '## Incident opened'},
          {'type': 14, 'id': 3, 'divider': true, 'spacing': 1},
          {
            'type': 1,
            'id': 4,
            'components': [
              {
                'type': 2,
                'id': 5,
                'style': 1,
                'label': 'Acknowledge',
                'custom_id': 'ack',
              },
            ],
          },
        ],
      },
    ];

    Map<String, dynamic> rawMessage({Object? components = _absent}) => {
      'id': '777888999',
      'author': {'id': '444555666', 'bot': true},
      'content': '',
      'embeds': <Map<String, dynamic>>[],
      'attachments': <Map<String, dynamic>>[],
      'channel_id': '111222333',
      'guild_id': '987654321',
      'timestamp': '2024-01-15T10:30:00.000Z',
      'edited_timestamp': null,
      'flags': 32768,
      if (!identical(components, _absent)) 'components': components,
    };

    test('round trip keeps the components verbatim', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      expect(message.content, isEmpty);
      expect(message.components, equals(rawComponents()));
    });

    test('normalize -> serialize -> deserialize -> serialize', () async {
      final first = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );
      final written = await serializer.deserialize(first);
      final second = await serializer.serialize(written);

      expect(second.components, equals(rawComponents()));
    });

    test('missing components key yields an empty list', () async {
      final message = await roundTrip(serializer, rawMessage());

      expect(message.components, isEmpty);
    });

    test('components list is read-only', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      expect(() => message.components.add({}), throwsUnsupportedError);
    });
  });
}
