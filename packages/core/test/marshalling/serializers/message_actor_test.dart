import 'package:mineral/src/api/common/embed/message_embed_type.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('Message actor', () {
    late MessageSerializer serializer;

    setUp(() {
      serializer = MessageSerializer(
        FakeMarshaller(cache: FakeCacheProvider()),
        fakeEntityContext(),
      );
    });

    Map<String, dynamic> rawMessage({bool withActor = true}) => {
      'id': '777888999',
      'author': {'id': '444555666', 'bot': false},
      if (withActor) 'actor': {'id': '123123123', 'username': 'someone'},
      'content': 'Hello',
      'embeds': <Map<String, dynamic>>[],
      'channel_id': '111222333',
      'guild_id': '987654321',
      'timestamp': '2024-01-15T10:30:00.000Z',
      'edited_timestamp': null,
    };

    test('reads actor.id', () async {
      final message = await roundTrip(serializer, rawMessage());

      expect(message.actorId, Snowflake('123123123'));
    });

    test('actorId is null without actor', () async {
      final message = await roundTrip(serializer, rawMessage(withActor: false));

      expect(message.actorId, isNull);
    });

    test('survives deserialize -> serialize', () async {
      final first = await roundTrip(serializer, rawMessage());
      final written = await serializer.deserialize(first);
      final second = await serializer.serialize(written);

      expect(written['actor_id'], '123123123');
      expect(second.actorId, Snowflake('123123123'));
    });
  });

  group('MessageEmbedType', () {
    test('has audio and components before unknown', () {
      expect(MessageEmbedType.audio.value, 'audio');
      expect(MessageEmbedType.components.value, 'components');
      final values = MessageEmbedType.values;
      expect(values.last, MessageEmbedType.unknown);
      expect(values[values.length - 3], MessageEmbedType.audio);
      expect(values[values.length - 2], MessageEmbedType.components);
    });
  });
}
