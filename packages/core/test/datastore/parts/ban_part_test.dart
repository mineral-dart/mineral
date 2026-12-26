import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/ban_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('BanPart', () {
    late FakeHttpClient http;
    late BanPart ban;
    late void Function() restore;

    void answer(List<Object> outcomes) {
      http = FakeHttpClient(outcomes);
      final dataStore = FakeDataStore(http);
      restore = createTestIoc(dataStore: dataStore).restore;
      ban = BanPart(FakeMarshaller(), dataStore);
    }

    tearDown(() => restore());

    Map<String, dynamic> raw(int id, {String? reason}) => {
      'reason': reason,
      'user': {'id': '$id', 'username': 'u$id', 'discriminator': '0'},
    };

    Object? bodyOf(int index) => http.requests[index].body;

    test('fetch reads the bans and forwards the page', () async {
      answer([
        FakeResponse<List<Map<String, dynamic>>>(200, [
          raw(1, reason: 'spam'),
          raw(2),
        ]),
      ]);

      final bans = await ban.fetch('222', limit: 2, after: Snowflake('9'));

      expect(http.calls.single, (method: 'GET', path: '/guilds/222/bans'));
      expect(http.requests.single.queryParameters, {
        'limit': '2',
        'after': '9',
      });
      expect(bans.keys, [Snowflake('1'), Snowflake('2')]);
      expect(bans[Snowflake('1')]!.reason, 'spam');
      expect(bans[Snowflake('1')]!.user.username, 'u1');
      expect(bans[Snowflake('2')]!.reason, isNull);
    });

    test('get reads one ban', () async {
      answer([FakeResponse<Map<String, dynamic>>(200, raw(1, reason: 'spam'))]);

      final found = await ban.get('222', '1');

      expect(http.calls.single, (method: 'GET', path: '/guilds/222/bans/1'));
      expect(found.user.id, Snowflake('1'));
    });

    test('remove sends DELETE with the reason', () async {
      answer([204]);

      await ban.remove('222', '1', reason: 'Appeal accepted');

      expect(http.calls.single, (method: 'DELETE', path: '/guilds/222/bans/1'));
      expect(
        http.requests.single.headers.map((header) => header.key),
        contains('X-Audit-Log-Reason'),
      );
    });

    test('addAll slices by 200 and merges the results', () async {
      FakeResponse<Map<String, dynamic>> result(
        List<String> banned,
        List<String> failed,
      ) => FakeResponse<Map<String, dynamic>>(200, {
        'banned_users': banned,
        'failed_users': failed,
      });
      answer([
        result(['1'], ['2']),
        result(['201'], []),
      ]);

      final outcome = await ban.addAll('222', [
        for (var id = 1; id <= 201; id++) Snowflake('$id'),
        Snowflake('1'),
      ], deleteSince: const Duration(hours: 1));

      expect(http.calls, [
        (method: 'POST', path: '/guilds/222/bulk-ban'),
        (method: 'POST', path: '/guilds/222/bulk-ban'),
      ]);
      final first = bodyOf(0);
      final json = first is String ? jsonDecode(first) : first;
      expect((json as Map)['user_ids'], hasLength(200));
      expect(json['delete_message_seconds'], 3600);
      expect(outcome.banned, [Snowflake('1'), Snowflake('201')]);
      expect(outcome.failed, [Snowflake('2')]);
    });

    test('an unknown ban throws', () async {
      answer([404]);

      await expectLater(
        ban.get('222', '1'),
        throwsA(isA<HttpStatusException>()),
      );
    });
  });
}
