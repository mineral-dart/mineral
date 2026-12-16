import 'package:mineral/src/api/common/attachment.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('Message attachments', () {
    late MessageSerializer serializer;

    setUp(() {
      serializer = MessageSerializer(
        FakeMarshaller(cache: FakeCacheProvider()),
        fakeEntityContext(),
      );
    });

    Map<String, dynamic> rawAttachment() => {
      'id': '1234567890',
      'filename': 'SPOILER_cat.png',
      'title': 'A cat',
      'description': 'alt text',
      'content_type': 'image/png',
      'size': 2048,
      'url': 'https://cdn.discordapp.com/attachments/1/2/cat.png',
      'proxy_url': 'https://media.discordapp.net/attachments/1/2/cat.png',
      'height': 100,
      'width': 200,
      'ephemeral': true,
      'duration_secs': 1.5,
      'waveform': 'AAEC',
      'flags': 8 | 32,
    };

    Map<String, dynamic> rawMessage({Object? attachments = _absent}) => {
      'id': '777888999',
      'author': {'id': '444555666', 'bot': false},
      'content': 'Hello',
      'embeds': <Map<String, dynamic>>[],
      'channel_id': '111222333',
      'guild_id': '987654321',
      'timestamp': '2024-01-15T10:30:00.000Z',
      'edited_timestamp': null,
      if (!identical(attachments, _absent)) 'attachments': attachments,
    };

    test('round trip keeps every attachment field', () async {
      final message = await roundTrip(
        serializer,
        rawMessage(attachments: [rawAttachment()]),
      );

      expect(message.attachments, hasLength(1));
      final a = message.attachments.single;
      expect(a.id, Snowflake('1234567890'));
      expect(a.filename, 'SPOILER_cat.png');
      expect(a.title, 'A cat');
      expect(a.description, 'alt text');
      expect(a.contentType, 'image/png');
      expect(a.size, 2048);
      expect(a.url, 'https://cdn.discordapp.com/attachments/1/2/cat.png');
      expect(
        a.proxyUrl,
        'https://media.discordapp.net/attachments/1/2/cat.png',
      );
      expect(a.height, 100);
      expect(a.width, 200);
      expect(a.isEphemeral, isTrue);
      expect(a.durationSecs, 1.5);
      expect(a.waveform, 'AAEC');
      expect(a.flags, [AttachmentFlag.isSpoiler, AttachmentFlag.isAnimated]);
      expect(a.isSpoiler, isTrue);
    });

    test('normalize -> serialize -> deserialize -> serialize', () async {
      final first = await roundTrip(
        serializer,
        rawMessage(attachments: [rawAttachment()]),
      );
      final written = await serializer.deserialize(first);
      final second = await serializer.serialize(written);

      expect(second.attachments.single.toJson(), rawAttachment());
    });

    test('missing attachments key yields an empty list', () async {
      final message = await roundTrip(serializer, rawMessage());

      expect(message.attachments, isEmpty);
    });

    test('sparse attachment parses with defaults', () {
      final a = Attachment.fromJson({
        'id': '1',
        'filename': 'SPOILER_a.txt',
        'size': 3,
        'url': 'u',
        'proxy_url': 'p',
      });

      expect(a.title, isNull);
      expect(a.isEphemeral, isFalse);
      expect(a.flags, isEmpty);
      expect(a.isSpoiler, isTrue);
      expect(
        Attachment.fromJson({
          'id': '1',
          'filename': 'a.txt',
          'size': 3,
          'url': 'u',
          'proxy_url': 'p',
        }).isSpoiler,
        isFalse,
      );
    });

    test('flag values match the reference', () {
      expect(AttachmentFlag.isClip.value, 1);
      expect(AttachmentFlag.containsSelfHarmContent.value, 128);
    });
  });
}

const _absent = Object();
