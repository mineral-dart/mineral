import 'package:mineral/src/infrastructure/internals/datastore/parts/member_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('MemberPart', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late MemberPart member;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      final iocResult = createTestIoc(dataStore: dataStore);
      restoreIoc = iocResult.restore;
      member = MemberPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    group('fetch', () {
      Map<String, dynamic> raw(int id) => {
        'user': {'id': '$id', 'username': 'u$id'},
        'roles': <String>[],
        'flags': 0,
        'joined_at': '2020-01-01T00:00:00.000000+00:00',
      };

      FakeResponse<List<Map<String, dynamic>>> page(int from, int count) =>
          FakeResponse<List<Map<String, dynamic>>>(200, [
            for (var i = from; i < from + count; i++) raw(i),
          ]);

      test('requests limit=1000 and paginates with after', () async {
        http = FakeHttpClient([page(1, 1000), page(1001, 3)]);
        dataStore = FakeDataStore(http);
        final ioc = createTestIoc(dataStore: dataStore);
        final previous = restoreIoc;
        restoreIoc = () {
          ioc.restore();
          previous();
        };
        member = MemberPart(FakeMarshaller(), dataStore);

        final members = await member.fetch('222', false);

        expect(members, hasLength(1003));
        expect(http.requests, hasLength(2));
        expect(http.requests[0].queryParameters, equals({'limit': '1000'}));
        expect(
          http.requests[1].queryParameters,
          equals({'limit': '1000', 'after': '1000'}),
        );
      });

      test('stops after a single short page', () async {
        http = FakeHttpClient([page(1, 2)]);
        dataStore = FakeDataStore(http);
        final ioc = createTestIoc(dataStore: dataStore);
        final previous = restoreIoc;
        restoreIoc = () {
          ioc.restore();
          previous();
        };
        member = MemberPart(FakeMarshaller(), dataStore);

        final members = await member.fetch('222', false);

        expect(members, hasLength(2));
        expect(http.requests, hasLength(1));
        expect(http.requests.single.queryParameters['limit'], equals('1000'));
      });
    });

    group('ban', () {
      test('sends PUT to /guilds/:guildId/bans/:memberId', () async {
        await member.ban(guildId: '222', memberId: '111', deleteSince: null);

        expect(http.calls, hasLength(1));
        expect(http.calls.single.method, equals('PUT'));
        expect(http.calls.single.path, equals('/guilds/222/bans/111'));
        expect(
          '${http.requests.single.body}',
          isNot(contains('delete_message_seconds')),
        );
      });

      test('sends the period of the messages to delete', () async {
        await member.ban(
          guildId: '222',
          memberId: '111',
          deleteSince: const Duration(days: 1),
        );

        expect('${http.requests.single.body}', contains('86400'));
      });
    });

    group('kick', () {
      test('sends DELETE to /guilds/:guildId/members/:memberId', () async {
        await member.kick(guildId: '222', memberId: '111');

        expect(http.calls, hasLength(1));
        expect(http.calls.single.method, equals('DELETE'));
        expect(http.calls.single.path, equals('/guilds/222/members/111'));
      });
    });
  });
}
