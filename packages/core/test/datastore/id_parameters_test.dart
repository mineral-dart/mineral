import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/ban_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/role_part.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_response.dart';
import '../helpers/ioc_test_helper.dart';

void main() {
  late FakeHttpClient http;
  late FakeDataStore dataStore;
  late void Function() restoreIoc;

  const first = '100000000000000001';
  const second = '100000000000000002';
  final third = Snowflake('100000000000000003');

  setUp(() {
    http = FakeHttpClient([
      FakeResponse<Map<String, dynamic>>(200, <String, dynamic>{}),
    ]);
    dataStore = FakeDataStore(http);
    restoreIoc = createTestIoc(dataStore: dataStore).restore;
  });

  tearDown(() => restoreIoc());

  test('an id is a String, a Snowflake or an int, sent as a string', () async {
    await RolePart(FakeMarshaller(), dataStore).sync(
      memberId: third,
      guildId: int.parse(second),
      roleIds: [first, int.parse(second), third],
      reason: null,
    );

    final request = http.requests.single;
    expect(
      request.url.path,
      endsWith('/guilds/$second/members/${third.value}'),
    );
    expect(request.body, {
      'roles': [first, second, third.value],
    });
  });

  test('the same id written in two ways is sent once', () async {
    await BanPart(
      FakeMarshaller(),
      dataStore,
    ).addAll(first, [second, Snowflake(second), int.parse(second)]);

    expect(http.requests.single.body, {
      'user_ids': [second],
    });
  });

  test('another type is refused instead of being read as no id', () {
    expect(() => Snowflake.nullable(Duration.zero), throwsArgumentError);
    expect(Snowflake.nullable(null), isNull);
  });
}
