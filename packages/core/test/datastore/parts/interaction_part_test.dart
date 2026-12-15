import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('InteractionPart', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late InteractionPart part;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
      part = InteractionPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    final id = Snowflake('111');

    group('waitInteraction', () {
      test('posts a deferred message callback to the callback route', () async {
        await part.waitInteraction(id, 'tok');

        expect(http.calls.single.method, equals('POST'));
        expect(
          http.calls.single.path,
          equals('/interactions/111/tok/callback'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['type'], equals(5));
      });
    });

    group('noReplyInteraction', () {
      test('posts a deferred update callback to the callback route', () async {
        await part.noReplyInteraction(id, 'tok', false);

        expect(http.calls.single.method, equals('POST'));
        expect(
          http.calls.single.path,
          equals('/interactions/111/tok/callback'),
        );
        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body['type'], equals(6));
      });
    });
  });
}
