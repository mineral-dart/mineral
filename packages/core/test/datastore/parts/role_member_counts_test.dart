import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/role_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('RolePart.fetchMemberCounts', () {
    late FakeHttpClient http;
    late void Function() restoreIoc;

    tearDown(() => restoreIoc());

    test(
      'GETs /guilds/:id/roles/member-counts and maps ids to counts',
      () async {
        http = FakeHttpClient([
          FakeResponse<Map<String, dynamic>>(200, {
            '613425648685547541': 1337,
            '1409696176629878905': 2,
            '697138785317814292': 67,
          }),
        ]);
        final dataStore = FakeDataStore(http);
        restoreIoc = createTestIoc(dataStore: dataStore).restore;
        final part = RolePart(FakeMarshaller(), dataStore);

        final counts = await part.fetchMemberCounts('222');

        expect(http.calls.single.method, equals('GET'));
        expect(
          http.calls.single.path,
          equals('/guilds/222/roles/member-counts'),
        );
        expect(counts, hasLength(3));
        expect(counts[Snowflake('613425648685547541')], equals(1337));
        expect(counts[Snowflake('1409696176629878905')], equals(2));
        expect(counts[Snowflake('697138785317814292')], equals(67));
      },
    );
  });
}
