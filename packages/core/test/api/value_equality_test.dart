import 'package:mineral/api.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/serializer_round_trip.dart';

const _guild = '100000000000000001';
const _role = '500000000000000001';

Map<String, dynamic> _roleJson({
  String name = 'staff',
  int color = 255,
  String permissions = '1024',
}) => {
  'id': _role,
  'guild_id': _guild,
  'name': name,
  'color': color,
  'hoist': false,
  'position': 1,
  'permissions': permissions,
  'managed': false,
  'mentionable': false,
  'flags': 0,
};

Map<String, dynamic> _messageJson({
  String content = 'hello',
  String field = 'one',
}) => {
  'id': '600000000000000001',
  'type': 0,
  'channel_id': '300000000000000001',
  'guild_id': _guild,
  'author': {
    'id': '200000000000000001',
    'username': 'alice',
    'discriminator': '0',
  },
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
  'embeds': [
    {
      'title': 'title',
      'type': 'rich',
      'fields': [
        {'name': 'field', 'value': field, 'inline': false},
      ],
    },
  ],
};

void main() {
  late FakeMarshaller marshaller;

  setUp(() => marshaller = FakeMarshaller(cache: FakeCacheProvider()));

  test('a renamed role keeps an equal color and equal permissions', () async {
    final serializer = marshaller.serializers.role;
    final before = await roundTrip(serializer, _roleJson());
    final after = await roundTrip(serializer, _roleJson(name: 'admin'));

    expect(after.name, isNot(before.name));
    expect(after.color, before.color);
    expect(after.colors, before.colors);
    expect(after.permissions, before.permissions);
  });

  test('a role with another color or permission has other values', () async {
    final serializer = marshaller.serializers.role;
    final before = await roundTrip(serializer, _roleJson());
    final after = await roundTrip(
      serializer,
      _roleJson(color: 65280, permissions: '8'),
    );

    expect(after.color, isNot(before.color));
    expect(after.colors, isNot(before.colors));
    expect(after.permissions, isNot(before.permissions));
  });

  test('an embed compares its nested fields', () async {
    final serializer = marshaller.serializers.message;
    final before = await roundTrip(serializer, _messageJson());
    final same = await roundTrip(serializer, _messageJson(content: 'bye'));
    final after = await roundTrip(serializer, _messageJson(field: 'two'));

    expect(same.embeds.single, before.embeds.single);
    expect(after.embeds.single, isNot(before.embeds.single));
  });

  test('the order of the permissions of an overwrite does not matter', () {
    final first = ChannelPermissionOverwrite.role(
      Snowflake(_role),
      allow: [Permission.viewChannel, Permission.sendMessages],
    );
    final second = ChannelPermissionOverwrite.role(
      Snowflake(_role),
      allow: [Permission.sendMessages, Permission.viewChannel],
    );
    final other = ChannelPermissionOverwrite.role(
      Snowflake(_role),
      allow: [Permission.viewChannel],
    );

    expect(first, second);
    expect({first, second, other}, hasLength(2));
  });

  test('two types are never equal', () {
    expect(Color('#ff0000'), Color.of(0xff0000));
    expect(
      Color('#000000'),
      isNot(PartialApplication(id: Snowflake(_role), flags: 0)),
    );
  });
}
