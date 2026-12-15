import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/thread_part.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_response.dart';

Map<String, dynamic> _thread(String id, {int type = 11}) => {
  'id': id,
  'type': type,
  'name': 'thread-$id',
  'guild_id': '200000000000000001',
  'parent_id': '100000000000000001',
  'last_message_id': null,
  'flags': 0,
  'rate_limit_per_user': 0,
  'bitrate': 0,
  'user_limit': 0,
  'rtc_region': null,
  'owner_id': '111000111000111000',
  'thread_metadata': {
    'archived': false,
    'archive_timestamp': null,
    'auto_archive_duration': 60,
    'locked': false,
  },
  'message_count': 0,
  'member_count': 0,
  'total_message_sent': 0,
};

void main() {
  late FakeHttpClient client;
  late ThreadPart part;

  void setUpWith(Map<String, dynamic> body) {
    client = FakeHttpClient([FakeResponse<Map<String, dynamic>>(200, body)]);
    final dataStore = FakeDataStore(client);
    part = ThreadPart(FakeMarshaller(dataStore: dataStore), dataStore);
  }

  group('ThreadPart', () {
    test('fetchActives reads the threads key of the response', () async {
      setUpWith({
        'threads': [_thread('300000000000000001')],
        'members': [],
        'has_more': false,
      });

      final result = await part.fetchActives('200000000000000001');

      expect(client.calls.single.path, endsWith('/threads/active'));
      expect(result.publicChannels.keys, [Snowflake('300000000000000001')]);
    });

    test('fetchPublicArchived reads the threads key of the response', () async {
      setUpWith({
        'threads': [_thread('300000000000000002')],
        'members': [],
        'has_more': false,
      });

      final result = await part.fetchPublicArchived('100000000000000001');

      expect(
        client.calls.single.path,
        endsWith('/channels/100000000000000001/threads/archived/public'),
      );
      expect(result.keys, [Snowflake('300000000000000002')]);
    });

    test(
      'fetchPrivateArchived reads the threads key of the response',
      () async {
        setUpWith({'threads': [], 'members': [], 'has_more': false});

        final result = await part.fetchPrivateArchived('100000000000000001');

        expect(
          client.calls.single.path,
          endsWith('/channels/100000000000000001/threads/archived/private'),
        );
        expect(result, isEmpty);
      },
    );
  });
}
