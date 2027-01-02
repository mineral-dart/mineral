import 'package:mineral/src/infrastructure/internals/datastore/parts/guild_part.dart';
import 'package:mineral/src/infrastructure/io/exceptions/http_status_exception.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/ioc_test_helper.dart';

final _throwsForbidden = throwsA(
  isA<HttpStatusException>().having((e) => e.statusCode, 'statusCode', 403),
);

void main() {
  group('GuildPart', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late GuildPart guild;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      final iocResult = createTestIoc(dataStore: dataStore);
      restoreIoc = iocResult.restore;
      guild = GuildPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    group('delete', () {
      test('sends DELETE to /guilds/:id', () async {
        await guild.delete('222', reason: null);

        expect(http.calls, hasLength(1));
        expect(http.calls.single.method, equals('DELETE'));
        expect(http.calls.single.path, equals('/guilds/222'));
      });

      test('throws when Discord refuses', () async {
        http = FakeHttpClient([403]);
        guild = GuildPart(FakeMarshaller(), FakeDataStore(http));

        await expectLater(guild.delete('222', reason: null), _throwsForbidden);
      });
    });

    group('update', () {
      test('throws when Discord refuses', () async {
        http = FakeHttpClient([403]);
        guild = GuildPart(FakeMarshaller(), FakeDataStore(http));

        await expectLater(
          guild.update('222', {'name': 'renamed'}, reason: null),
          _throwsForbidden,
        );
      });
    });
  });
}
