import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/channel_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/thread_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../packets/helpers/packet_test_helpers.dart';

Map<String, dynamic> _message(
  int id, {
  String content = '',
  List<Map<String, dynamic>> components = const [],
  List<Map<String, dynamic>> attachments = const [],
  List<Map<String, dynamic>> embeds = const [],
}) => {
  'id': '$id',
  'channel_id': '10',
  'content': content,
  'author': {'id': '42', 'username': 'ada'},
  'timestamp': '2026-12-27T10:00:00.000000+00:00',
  'edited_timestamp': null,
  'components': components,
  'attachments': attachments,
  'embeds': embeds,
};

void main() {
  group('permission overwrites', () {
    late FakeHttpClient http;
    late ChannelPart part;

    setUp(() {
      http = FakeHttpClient();
      part = ChannelPart(FakeMarshaller(), FakeDataStore(http));
    });

    test('puts the overwrite of a member', () async {
      await part.setPermissionOverwrite(
        '10',
        ChannelPermissionOverwrite.member(
          Snowflake('42'),
          allow: [Permission.viewChannel, Permission.sendMessages],
          deny: [Permission.addReactions],
        ),
        reason: 'ticket',
      );

      expect(http.calls.single.method, 'PUT');
      expect(http.calls.single.path, endsWith('/channels/10/permissions/42'));
      expect(http.requests.single.body, {
        'type': 1,
        'allow': '3072',
        'deny': '64',
      });
      expect(
        http.requests.single.headers.map((header) => header.value),
        contains('ticket'),
      );
    });

    test('puts the overwrite of a role', () async {
      await part.setPermissionOverwrite(
        '10',
        ChannelPermissionOverwrite.role(
          Snowflake('7'),
          deny: [Permission.viewChannel],
        ),
      );

      expect(http.requests.single.body, {
        'type': 0,
        'allow': '0',
        'deny': '1024',
      });
    });

    test('refuses an overwrite without a known target', () async {
      await expectLater(
        part.setPermissionOverwrite(
          '10',
          ChannelPermissionOverwrite(
            id: '7',
            type: ChannelPermissionOverwriteType.unknown,
          ),
        ),
        throwsArgumentError,
      );
      expect(http.calls, isEmpty);
    });

    test('deletes an overwrite', () async {
      await part.removePermissionOverwrite('10', '42');

      expect(http.calls.single.method, 'DELETE');
      expect(http.calls.single.path, endsWith('/channels/10/permissions/42'));
    });
  });

  test('adds and removes a thread member', () async {
    final http = FakeHttpClient();
    final part = ThreadPart(FakeMarshaller(), FakeDataStore(http));

    await part.addMember('10', '42');
    await part.removeMember('10', '42');

    expect(http.calls.map((call) => call.method), ['PUT', 'DELETE']);
    expect(
      http.calls.map((call) => call.path),
      everyElement(endsWith('/channels/10/thread-members/42')),
    );
  });

  group('message history', () {
    late FakeHttpClient http;
    late EntityContext ctx;

    MessageManager<Message> messagesOf(List<List<int>> pages) {
      http = FakeHttpClient([
        for (final page in pages)
          FakeResponse<List<dynamic>>(200, [
            for (final id in page) _message(id),
          ]),
      ]);
      final dataStore = FakeDataStore(http);
      ctx = buildCtx(
        dataStore: buildMockDs(
          message: MessagePart(FakeMarshaller(dataStore: dataStore), dataStore),
        ),
      );
      return MessageManager(Snowflake('10'), ctx: ctx);
    }

    test('reads page after page until the start of the channel', () async {
      final messages = messagesOf([
        [for (var id = 350; id > 250; id--) id],
        [250, 249],
      ]);

      final ids = await messages.history().map((m) => m.id.value).toList();

      expect(ids, hasLength(102));
      expect(ids.first, '350');
      expect(ids.last, '249');
      expect(http.requests.first.url.query, 'limit=100');
      expect(http.requests.last.url.query, 'before=251&limit=100');
    });

    test('asks only for the messages left under the limit', () async {
      final messages = messagesOf([
        [for (var id = 350; id > 250; id--) id],
        [for (var id = 250; id > 230; id--) id],
      ]);

      expect(await messages.history(limit: 120).length, 120);
      expect(http.calls, hasLength(2));
      expect(http.requests.last.url.query, 'before=251&limit=20');
    });

    test('stops requesting pages when the stream is cancelled', () async {
      final messages = messagesOf([
        [for (var id = 350; id > 250; id--) id],
      ]);

      await messages.history().first;

      expect(http.calls, hasLength(1));
    });
  });

  test('the transcript lists the messages from the oldest', () async {
    final http = FakeHttpClient([
      FakeResponse<List<dynamic>>(200, [
        _message(
          3,
          components: [
            {
              'type': 17,
              'components': [
                {'type': 10, 'content': 'Ticket closed'},
                {
                  'type': 24,
                  'items': [
                    {
                      'label': 'Reason',
                      'components': [
                        {'type': 10, 'content': 'Solved'},
                      ],
                    },
                  ],
                },
              ],
            },
          ],
        ),
        _message(
          2,
          embeds: [
            {'title': 'Order', 'description': 'Paid'},
          ],
          attachments: [
            {
              'id': '9',
              'filename': 'a.png',
              'size': 1,
              'url': 'https://cdn.test/a.png',
              'proxy_url': 'https://cdn.test/a.png',
            },
          ],
        ),
        _message(1, content: 'Hello'),
      ]),
    ]);
    final dataStore = FakeDataStore(http);
    final messages = MessageManager<Message>(
      Snowflake('10'),
      ctx: buildCtx(
        dataStore: buildMockDs(
          message: MessagePart(FakeMarshaller(dataStore: dataStore), dataStore),
        ),
      ),
    );

    final file = await messages.transcript(name: 'ticket-1.txt');

    expect(file.item.url, 'attachment://ticket-1.txt');
    expect(
      utf8.decode(file.item.bytes!),
      '[2026-12-27T10:00:00.000Z] ada: Hello\n'
      '[2026-12-27T10:00:00.000Z] ada: Order\n'
      'Paid\n'
      'https://cdn.test/a.png\n'
      '[2026-12-27T10:00:00.000Z] ada: Ticket closed\n'
      'Reason\n'
      'Solved\n',
    );
  });
}
