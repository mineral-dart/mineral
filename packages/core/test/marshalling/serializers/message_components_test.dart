import 'package:mineral/api.dart';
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
        'spoiler': false,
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

    void expectIncident(Message message) {
      final container = message.components.single as Container;
      expect(container.color?.toInt(), 16711680);
      expect(container.spoiler, isFalse);

      final [text, separator, row] = container.components;
      expect((text as TextDisplay).content, '## Incident opened');
      expect((separator as Separator).divider, isTrue);
      expect(separator.spacing, SeparatorSize.small);

      final button = (row as ActionRow).components.single as Button;
      expect(button.style, ButtonType.primary);
      expect(button.customId, 'ack');
      expect(button.label, 'Acknowledge');
    }

    test('round trip types the components', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      expect(message.content, isEmpty);
      expectIncident(message);
    });

    test('round trip keeps the raw components verbatim', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      expect(message.rawComponents, equals(rawComponents()));
    });

    test('normalize -> serialize -> deserialize -> serialize', () async {
      final first = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );
      final written = await serializer.deserialize(first);
      final second = await serializer.serialize(written);

      expect(second.rawComponents, equals(rawComponents()));
      expectIncident(second);
    });

    test('missing components key yields empty lists', () async {
      final message = await roundTrip(serializer, rawMessage());

      expect(message.components, isEmpty);
      expect(message.rawComponents, isEmpty);
    });

    test('component lists are read-only', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      expect(() => message.rawComponents.add({}), throwsUnsupportedError);
      expect(
        () => message.components.add(TextDisplay('x')),
        throwsUnsupportedError,
      );
    });

    test('components can be sent back through a builder', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(components: rawComponents()),
      );

      final built = MessageBuilder.fromComponents(message.components).build();
      final container = built.single;

      expect(container['type'], 17);
      expect(container['accent_color'], 16711680);
      final children = container['components'] as List<dynamic>;
      expect(children[0], {'type': 10, 'content': '## Incident opened'});
      expect(children[1], {'type': 14, 'divider': true, 'spacing': 1});
      expect(children[2], {
        'type': 1,
        'components': [
          {'type': 2, 'style': 1, 'custom_id': 'ack', 'label': 'Acknowledge'},
        ],
      });
    });
  });
}
