import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_serializer.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_member.dart';
import '../helpers/fake_user.dart';
import '../helpers/fake_websocket_orchestrator.dart';

final class _FakeDataStore implements DataStoreContract {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  final ctx = EntityContext(
    datastore: _FakeDataStore(),
    wss: FakeWebsocketOrchestrator(),
    logger: FakeLogger(),
    runtimeState: RuntimeState(),
  );

  Role role(String id, {String name = 'crew'}) => Role(
    ctx: ctx,
    id: Snowflake(id),
    name: name,
    color: Color.of(0),
    hoist: false,
    position: 1,
    permissions: Permissions.fromInt(0),
    managed: false,
    mentionable: false,
    flags: 0,
    icon: null,
    unicodeEmoji: null,
    guildId: Snowflake('7'),
  );

  Member member(String guildId) => Member(
    ctx: ctx,
    id: Snowflake('42'),
    username: 'bob',
    nickname: null,
    globalName: null,
    discriminator: '0',
    assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
    flags: MemberFlagsManager([], ctx: ctx),
    premiumSince: null,
    publicFlags: 0,
    roles: MemberRoleManager([], Snowflake(guildId), Snowflake('42'), ctx: ctx),
    isBot: false,
    isPending: false,
    excludedUntil: null,
    mfaEnabled: false,
    locale: null,
    premiumType: .none,
    joinedAt: null,
    permissions: Permissions.fromInt(0),
    accentColor: null,
    guildId: Snowflake(guildId),
  );

  Future<Channel?> channel(int type, {String name = 'general'}) async {
    final serializer = ChannelSerializer(
      FakeMarshaller(cache: FakeCacheProvider()),
      ctx,
    );
    return await serializer.serialize(
      await serializer.normalize({
        'id': '300',
        'type': type,
        'guild_id': '7',
        'name': name,
        'position': 0,
        'permission_overwrites': <dynamic>[],
      }),
    );
  }

  group('Snowflake', () {
    test('is compared and hashed by its value', () {
      expect(Snowflake('1') == Snowflake('1'), isTrue);
      expect(Snowflake('1') == Snowflake('2'), isFalse);
      expect(Snowflake('1').hashCode, Snowflake('1').hashCode);
      expect({Snowflake('1'), Snowflake('1')}, hasLength(1));
    });
  });

  group('same entity', () {
    test('a role with the same id is equal, whatever its fields', () {
      final a = role('1');
      final b = role('1', name: 'renamed');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('a role with another id is not equal', () {
      expect(role('1'), isNot(role('2')));
    });

    test('a user with the same id is equal', () async {
      expect(await fakeUser('3'), await fakeUser('3'));
      expect(await fakeUser('3'), isNot(await fakeUser('4')));
    });

    test('a channel with the same id is equal, whatever its name', () async {
      final a = await channel(0);
      final b = await channel(0, name: 'renamed');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test(
      'a text channel and a voice channel with one id are not equal',
      () async {
        expect(await channel(0), isNot(await channel(2)));
      },
    );

    test('an emoji is compared by its id, a unicode emoji by its name', () {
      final a = Emoji(
        Snowflake('7'),
        ctx: ctx,
        id: Snowflake('9'),
        name: 'wave',
        roles: {},
        managed: false,
        available: true,
        animated: false,
      );
      final b = Emoji(
        Snowflake('7'),
        ctx: ctx,
        id: Snowflake('9'),
        name: 'renamed',
        roles: {},
        managed: false,
        available: true,
        animated: false,
      );

      expect(a, b);
      expect(PartialEmoji.fromUnicode('👍'), PartialEmoji.fromUnicode('👍'));
      expect(
        PartialEmoji.fromUnicode('👍'),
        isNot(PartialEmoji.fromUnicode('👎')),
      );
      expect(a, isNot(PartialEmoji(a.id, a.name, false)));
    });
  });

  group('member', () {
    test('a member is equal to itself in the same guild', () {
      expect(member('7'), member('7'));
      expect(member('7').hashCode, member('7').hashCode);
    });

    test('a member in two guilds is not equal', () {
      expect(member('7'), isNot(member('8')));
    });

    test('a user is not equal to the member with the same id', () async {
      final user = await fakeUser('42');

      expect(user, isNot(fakeMember(ctx)));
      expect(fakeMember(ctx), isNot(user));
    });
  });

  group('collections', () {
    test('a Set keeps one object per entity', () {
      final set = {role('1'), role('1', name: 'renamed'), role('2')};

      expect(set, hasLength(2));
      expect(set.contains(role('1', name: 'other')), isTrue);
    });

    test('a Map finds a value with another object of the entity', () {
      final map = {role('1'): 'first', role('2'): 'second'};

      expect(map[role('1', name: 'renamed')], 'first');
    });

    test('a list finds the entity whatever its fields', () {
      expect([role('1'), role('2')].indexOf(role('2', name: 'x')), 1);
    });
  });
}
