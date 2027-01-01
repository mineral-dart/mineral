import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/mocks.dart';
import '../packets/helpers/packet_test_helpers.dart';

class _GuildPart extends Mock implements GuildPartContract {}

class _RolePart extends Mock implements RolePartContract {}

void main() {
  const guildId = '222';
  const ownerId = '000000000000000001';

  late EntityContext ctx;
  late _RolePart rolePart;

  Role role(String id, int position) => Role(
    ctx: ctx,
    id: Snowflake(id),
    name: id,
    color: Color.of(0),
    hoist: false,
    position: position,
    permissions: Permissions.fromInt(0),
    managed: false,
    mentionable: false,
    flags: 0,
    icon: null,
    unicodeEmoji: null,
    guildId: Snowflake(guildId),
  );

  Member member(String id, [List<String> roles = const []]) => Member(
    ctx: ctx,
    id: Snowflake(id),
    username: id,
    nickname: null,
    globalName: null,
    discriminator: '0',
    assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
    flags: MemberFlagsManager([], ctx: ctx),
    premiumSince: null,
    publicFlags: 0,
    roles: MemberRoleManager(
      [for (final role in roles) Snowflake(role)],
      Snowflake(guildId),
      Snowflake(id),
      ctx: ctx,
    ),
    isBot: false,
    isPending: false,
    timeout: MemberTimeout(duration: null),
    mfaEnabled: false,
    locale: null,
    premiumType: PremiumTier.none,
    joinedAt: null,
    permissions: Permissions.fromInt(0),
    accentColor: null,
    guildId: Snowflake(guildId),
  );

  setUp(() {
    final guildPart = _GuildPart();
    rolePart = _RolePart();
    final ds = MockDataStore();
    when(() => ds.guild).thenReturn(guildPart);
    when(() => ds.role).thenReturn(rolePart);
    ctx = buildCtx(dataStore: ds);
    when(
      () => guildPart.get(guildId, false),
    ).thenAnswer((_) async => buildMinimalGuild(guildId, ctx));
    final all = {
      for (final role in [
        role(guildId, 0),
        role('900', 1),
        role('1000', 1),
        role('30', 5),
      ])
        role.id: role,
    };
    when(() => rolePart.getMany(guildId, any())).thenAnswer((invocation) async {
      final ids = (invocation.positionalArguments[1] as Iterable<Object>).map(
        Snowflake.parse,
      );
      return {
        for (final id in ids)
          if (all[id] case final found?) id: found,
      };
    });
  });

  group('Member.isAbove', () {
    test('compares the highest role of both members', () async {
      final admin = member('2', ['900', '30']);
      final moderator = member('3', ['900']);

      expect(await admin.isAbove(moderator), isTrue);
      expect(await moderator.isAbove(admin), isFalse);
    });

    test('ranks the oldest role first at the same position', () async {
      expect(await member('2', ['900']).isAbove(member('3', ['1000'])), isTrue);
      expect(
        await member('2', ['1000']).isAbove(member('3', ['900'])),
        isFalse,
      );
    });

    test('is false between members with the same highest role', () async {
      expect(await member('2', ['30']).isAbove(member('3', ['30'])), isFalse);
    });

    test('is true above a member without a role only', () async {
      expect(await member('2', ['900']).isAbove(member('3')), isTrue);
      expect(await member('2').isAbove(member('3')), isFalse);
    });

    test('puts the owner above everyone, without reading the roles', () async {
      final owner = member(ownerId);
      final admin = member('2', ['30']);

      expect(await owner.isAbove(admin), isTrue);
      expect(await admin.isAbove(owner), isFalse);
      expect(await owner.isAbove(member(ownerId)), isFalse);
      verifyNever(() => rolePart.getMany(any(), any()));
    });
  });

  test('isAbove reads the roles of both members in one call', () async {
    await member('2', ['900', '30']).isAbove(member('3', ['1000']));

    final ids =
        verify(() => rolePart.getMany(guildId, captureAny())).captured.single
            as Iterable<Object>;
    expect(ids.map((id) => id.toString()).toSet(), {'900', '30', '1000'});
  });

  test('roles.highest', () async {
    expect(
      (await member('2', ['900', '30']).roles.highest())?.id,
      Snowflake('30'),
    );
    expect(await member('2').roles.highest(), isNull);
  });
}
