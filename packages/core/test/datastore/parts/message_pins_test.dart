import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/managers/message_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_logger.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/fake_websocket_orchestrator.dart';
import '../../helpers/ioc_test_helper.dart';

Map<String, dynamic> _rawMessage(String id) => {
  'id': id,
  'author': {'id': '444555666', 'bot': false},
  'content': 'pinned $id',
  'embeds': <Map<String, dynamic>>[],
  'channel_id': '111',
  'guild_id': '987654321',
  'timestamp': '2024-01-15T10:30:00.000Z',
  'edited_timestamp': null,
};

Map<String, dynamic> _pinsBody() => {
  'items': [
    {
      'pinned_at': '2024-03-01T12:00:00.000000+00:00',
      'message': _rawMessage('1'),
    },
    {
      'pinned_at': '2024-02-01T12:00:00.000000+00:00',
      'message': _rawMessage('2'),
    },
  ],
  'has_more': true,
};

final class _RecordingMessagePart implements MessagePartContract {
  Object? channelId;
  DateTime? before;
  int? limit;

  @override
  Future<MessagePinPage<T>> fetchPins<T extends Message>(
    Object channelId, {
    DateTime? before,
    int? limit,
  }) async {
    this.channelId = channelId;
    this.before = before;
    this.limit = limit;
    return MessagePinPage<T>(items: const [], hasMore: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore implements DataStoreContract {
  @override
  final MessagePartContract message;

  _FakeDataStore(this.message);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('MessagePart pins', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late MessagePart part;
    late void Function() restoreIoc;

    void rebuild([List<Object> outcomes = const []]) {
      http = FakeHttpClient(outcomes);
      dataStore = FakeDataStore(http);
      final marshaller = FakeMarshaller();
      restoreIoc = createTestIoc(
        dataStore: dataStore,
        marshaller: marshaller,
      ).restore;
      part = MessagePart(marshaller, dataStore);
    }

    tearDown(() => restoreIoc());

    test('pin uses PUT /channels/:id/messages/pins/:id', () async {
      rebuild();
      await part.pin(Snowflake('111'), Snowflake('222'));

      expect(http.calls.single.method, equals('PUT'));
      expect(http.calls.single.path, equals('/channels/111/messages/pins/222'));
    });

    test('unpin uses DELETE /channels/:id/messages/pins/:id', () async {
      rebuild();
      await part.unpin(Snowflake('111'), Snowflake('222'));

      expect(http.calls.single.method, equals('DELETE'));
      expect(http.calls.single.path, equals('/channels/111/messages/pins/222'));
    });

    test('fetchPins parses items and has_more', () async {
      rebuild([FakeResponse<Map<String, dynamic>>(200, _pinsBody())]);

      final page = await part.fetchPins<Message>('111');

      expect(http.calls.single.method, equals('GET'));
      expect(http.calls.single.path, equals('/channels/111/messages/pins'));
      expect(http.requests.single.queryParameters, isEmpty);
      expect(page.hasMore, isTrue);
      expect(page.items, hasLength(2));
      expect(page.items.first.message.id, equals(Snowflake('1')));
      expect(page.items.first.pinnedAt, equals(DateTime.utc(2024, 3, 1, 12)));
      expect(page.items.last.message.content, equals('pinned 2'));
    });

    test('fetchPins sends before as ISO8601 and limit', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(200, {
          'items': <dynamic>[],
          'has_more': false,
        }),
      ]);

      final before = DateTime.utc(2024, 2, 1, 12);
      final page = await part.fetchPins<Message>(
        '111',
        before: before,
        limit: 25,
      );

      expect(http.requests.single.queryParameters, {
        'before': before.toIso8601String(),
        'limit': '25',
      });
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });
  });

  group('MessageManager.fetchPins', () {
    test('delegates to the part', () async {
      final part = _RecordingMessagePart();
      final manager = MessageManager<Message>(
        Snowflake('10'),
        ctx: EntityContext(
          datastore: _FakeDataStore(part),
          wss: FakeWebsocketOrchestrator(),
          logger: FakeLogger(),
          runtimeState: RuntimeState(),
        ),
      );
      final before = DateTime.utc(2024);

      final page = await manager.fetchPins<Message>(before: before, limit: 5);

      expect(part.channelId, equals('10'));
      expect(part.before, equals(before));
      expect(part.limit, equals(5));
      expect(page.hasMore, isFalse);
    });
  });
}
