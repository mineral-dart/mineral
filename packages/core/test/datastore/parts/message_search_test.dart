import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/message_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

Map<String, dynamic> _rawMessage(String id) => {
  'id': id,
  'author': {'id': '444555666', 'bot': false},
  'content': 'hit $id',
  'embeds': <Map<String, dynamic>>[],
  'channel_id': '111',
  'guild_id': '987654321',
  'timestamp': '2024-01-15T10:30:00.000Z',
  'edited_timestamp': null,
};

void main() {
  group('MessageSearchQuery.toQuery', () {
    test('is empty by default', () {
      expect(const MessageSearchQuery().toQuery(), isEmpty);
    });

    test('serializes scalars', () {
      final query = const MessageSearchQuery(
        limit: 10,
        offset: 20,
        maxId: '9',
        minId: '1',
        slop: 3,
        content: 'hello world',
        mentionEveryone: true,
        pinned: false,
        includeNsfw: true,
        sortBy: MessageSearchSortBy.relevance,
        sortOrder: MessageSearchSortOrder.asc,
      ).toQuery();

      expect(query, {
        'limit': ['10'],
        'offset': ['20'],
        'max_id': ['9'],
        'min_id': ['1'],
        'slop': ['3'],
        'content': ['hello world'],
        'mention_everyone': ['true'],
        'pinned': ['false'],
        'include_nsfw': ['true'],
        'sort_by': ['relevance'],
        'sort_order': ['asc'],
      });
    });

    test('serializes typed enums with their wire values', () {
      final query = const MessageSearchQuery(
        has: [MessageSearchHas.image, MessageSearchHas.snapshot],
        authorType: [MessageSearchAuthorType.bot],
        embedType: [MessageSearchEmbedType.gif],
        channelIds: ['5'],
        authorIds: ['6'],
      ).toQuery();

      expect(query['has'], equals(['image', 'snapshot']));
      expect(query['author_type'], equals(['bot']));
      expect(query['embed_type'], equals(['gif']));
      expect(query['channel_id'], equals(['5']));
      expect(query['author_id'], equals(['6']));
    });

    test('negates types with a dash prefix', () {
      final query = const MessageSearchQuery(
        notHas: [MessageSearchHas.link],
        notAuthorType: [MessageSearchAuthorType.webhook],
      ).toQuery();

      expect(query['has'], equals(['-link']));
      expect(query['author_type'], equals(['-webhook']));
    });
  });

  group('MessagePart.search', () {
    late FakeHttpClient http;
    late MessagePart part;
    late void Function() restoreIoc;

    void rebuild(List<Object> outcomes) {
      http = FakeHttpClient(outcomes);
      final dataStore = FakeDataStore(http);
      final marshaller = FakeMarshaller();
      restoreIoc = createTestIoc(
        dataStore: dataStore,
        marshaller: marshaller,
      ).restore;
      part = MessagePart(marshaller, dataStore);
    }

    tearDown(() => restoreIoc());

    test('sends GET /guilds/:id/messages/search with the query', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(200, {
          'doing_deep_historical_index': false,
          'total_results': 0,
          'messages': <dynamic>[],
        }),
      ]);

      await part.search(
        '987',
        const MessageSearchQuery(content: 'hi', limit: 5),
      );

      expect(http.calls.single.method, equals('GET'));
      expect(http.calls.single.path, equals('/guilds/987/messages/search'));
      expect(http.requests.single.url.queryParameters, {
        'limit': '5',
        'content': 'hi',
      });
    });

    test('repeats the key of an array parameter', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(200, {
          'doing_deep_historical_index': false,
          'total_results': 0,
          'messages': <dynamic>[],
        }),
      ]);

      await part.search('987', const MessageSearchQuery(authorIds: ['1', '2']));

      expect(http.requests.single.url.queryParametersAll, {
        'author_id': ['1', '2'],
      });
    });

    test('throws when Discord has not indexed the guild yet', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(202, {
          'message': 'Index not yet available. Try again later',
          'code': 110000,
          'retry_after': 2,
        }),
      ]);

      await expectLater(
        part.search('987', const MessageSearchQuery()),
        throwsA(
          isA<MessageSearchIndexNotReady>().having(
            (error) => error.retryAfter,
            'retryAfter',
            const Duration(seconds: 2),
          ),
        ),
      );
    });

    test('flattens the nested messages arrays', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(200, {
          'doing_deep_historical_index': true,
          'total_results': 42,
          'messages': [
            [_rawMessage('1')],
            [_rawMessage('2'), _rawMessage('3')],
          ],
        }),
      ]);

      final result = await part.search('987', const MessageSearchQuery());

      expect(result.totalResults, equals(42));
      expect(result.doingDeepHistoricalIndex, isTrue);
      expect(
        result.messages.map((e) => e.id),
        equals([Snowflake('1'), Snowflake('2'), Snowflake('3')]),
      );
      expect(result.messages.first.content, equals('hit 1'));
    });
  });
}
