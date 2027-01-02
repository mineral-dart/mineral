import 'package:mineral/api.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_entity_context.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/raw_payloads.dart';

Map<String, dynamic> _payload() => {
  'id': '10',
  'application_id': '11',
  'token': 'tok',
  'version': 1,
  'channel_id': '12',
  'message': {'id': '13', 'channel_id': '12'},
  'data': {'custom_id': 'menu'},
};

void main() {
  late FakeHttpClient http;

  setUp(() => http = FakeHttpClient());

  test('a guild select is built from the payload without a request', () async {
    final context = await GuildSelectContext.fromMap(
      FakeMarshaller(),
      FakeDataStore(http),
      fakeEntityContext(),
      {
        ..._payload(),
        'guild_id': '20',
        'member': {
          'user': rawUser('3'),
          'roles': <String>[],
          'joined_at': '2024-01-01T00:00:00.000Z',
          'flags': 0,
          'permissions': '0',
        },
      },
    );

    expect(http.calls, isEmpty);
    expect(context.member.id, Snowflake('3'));
    expect(context.userId, Snowflake('3'));
    expect(context.guildId, Snowflake('20'));
    expect(context.channelId, Snowflake('12'));
    expect(context.user, isNull);
  });

  test(
    'a private select is built from the payload without a request',
    () async {
      final context = await PrivateSelectContext.fromMap(
        FakeMarshaller(),
        FakeDataStore(http),
        fakeEntityContext(),
        {..._payload(), 'user': rawUser('3')},
      );

      expect(http.calls, isEmpty);
      expect(context.user.id, Snowflake('3'));
      expect(context.userId, Snowflake('3'));
      expect(context.guildId, isNull);
      expect(context.member, isNull);
    },
  );
}
