import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

import 'support/run_command.dart';

void main() {
  late TestBot bot;
  late TestUser user;
  late TestGuild guild;

  setUp(() async {
    bot = await TestBot.create();
    user = TestUserBuilder().build();
    guild = TestGuildBuilder().build();
  });

  tearDown(() => bot.dispose());

  TestRole role(List<Permission> permissions, {String? id}) {
    final builder = TestRoleBuilder()
        .ofGuild(guild)
        .withPermissions(permissions);
    return (id == null ? builder : builder.withId(id)).build();
  }

  Future<Permissions> permissionsOf({
    List<TestRole> roles = const [],
    TestGuild? in_,
  }) async {
    final place = in_ ?? guild;
    final builder = TestMemberBuilder().ofGuild(place).withUser(user);
    for (final r in roles) {
      builder.withRole(r);
    }
    bot.dataStore.seed(
      guilds: [place],
      roles: roles,
      members: [builder.build()],
    );
    late Permissions permissions;
    await runInGuild(bot, place, (ctx) async {
      permissions = ctx.member.permissions;
      final fetched = await ctx.member.fetchPermissions();
      expect(fetched.raw, permissions.raw);
    }, invokedBy: user);
    return permissions;
  }

  test('a member without role has no permission', () async {
    final permissions = await permissionsOf();

    expect(permissions.has(Permission.banMembers), isFalse);
    expect(permissions.list, isEmpty);
  });

  test('the permissions of the roles are added together', () async {
    final permissions = await permissionsOf(
      roles: [
        role([Permission.banMembers]),
        role([Permission.kickMembers, Permission.viewChannel]),
      ],
    );

    expect(permissions.has(Permission.banMembers), isTrue);
    expect(permissions.has(Permission.kickMembers), isTrue);
    expect(permissions.has(Permission.manageChannels), isFalse);
  });

  test('the role of the guild id applies to everyone', () async {
    final everyone = role([Permission.sendMessages], id: guild.id);

    final permissions = await permissionsOf(roles: [everyone]);

    expect(permissions.has(Permission.sendMessages), isTrue);
  });

  test('administrator grants every permission', () async {
    final permissions = await permissionsOf(
      roles: [
        role([Permission.administrator]),
      ],
    );

    for (final permission in Permission.values.where(
      (p) => p != Permission.unknown,
    )) {
      expect(permissions.has(permission), isTrue, reason: '$permission');
    }
  });

  test('the owner of the guild has every permission', () async {
    final owned = TestGuildBuilder().ownedBy(user).build();

    final permissions = await permissionsOf(in_: owned);

    expect(permissions.has(Permission.manageGuilds), isTrue);
    expect(permissions.has(Permission.administrator), isTrue);
  });

  test('a member that was not seeded has no permission', () async {
    late Permissions permissions;
    await runInGuild(bot, guild, (ctx) async {
      permissions = ctx.member.permissions;
    }, invokedBy: user);

    expect(permissions.has(Permission.banMembers), isFalse);
  });

  test('the role payload carries its permissions', () {
    final json = role([
      Permission.banMembers,
      Permission.kickMembers,
    ]).toRawJson();

    expect(json['permissions'], '6');
  });
}
