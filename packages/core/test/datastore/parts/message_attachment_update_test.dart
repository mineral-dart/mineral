import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

Map<String, dynamic> _rawMessage() => {
  'id': '222',
  'author': {'id': '444555666', 'bot': false},
  'content': 'with a file',
  'embeds': <Map<String, dynamic>>[],
  'attachments': [
    {
      'id': '900',
      'filename': 'cat.png',
      'description': 'a cat',
      'content_type': 'image/png',
      'size': 1024,
      'url': 'https://cdn.discordapp.com/attachments/111/900/cat.png',
      'proxy_url': 'https://media.discordapp.net/attachments/111/900/cat.png',
      'flags': 8,
    },
  ],
  'channel_id': '111',
  'guild_id': '987654321',
  'timestamp': '2024-01-15T10:30:00.000Z',
  'edited_timestamp': '2024-01-15T10:31:00.000Z',
};

void main() {
  group('MessagePart.updateAttachments', () {
    late FakeHttpClient http;
    late MessagePart part;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient([
        FakeResponse<Map<String, dynamic>>(200, _rawMessage()),
      ]);
      final dataStore = FakeDataStore(http);
      final marshaller = FakeMarshaller();
      restoreIoc = createTestIoc(
        dataStore: dataStore,
        marshaller: marshaller,
      ).restore;
      part = MessagePart(marshaller, dataStore);
    });

    tearDown(() => restoreIoc());

    test('patches the message with the attachments to keep', () async {
      await part.updateAttachments<Message>(
        id: '222',
        channelId: '111',
        attachments: [
          AttachmentUpdate(
            Snowflake('900'),
            description: 'a cat',
            isSpoiler: true,
          ),
          AttachmentUpdate(Snowflake('901')),
        ],
      );

      expect(http.calls.single.method, equals('PATCH'));
      expect(http.calls.single.path, equals('/channels/111/messages/222'));
      expect(http.requests.single.body, {
        'attachments': [
          {'id': '900', 'description': 'a cat', 'is_spoiler': true},
          {'id': '901'},
        ],
      });
    });

    test('returns the edited message with its attachments', () async {
      final message = await part.updateAttachments<Message>(
        id: '222',
        channelId: '111',
        attachments: [AttachmentUpdate(Snowflake('900'), isSpoiler: true)],
      );

      expect(message.attachments.single.id, equals(Snowflake('900')));
      expect(message.attachments.single.isSpoiler, isTrue);
    });
  });
}
