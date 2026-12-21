import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Ping implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('pong'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('ping')
      ..setDescription('Replies pong')
      ..setHandle(handle);
  }
}

final class _Boom implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    throw StateError('command exploded');
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('boom')
      ..setDescription('Always fails')
      ..setHandle(handle);
  }
}

final class _AutoRole extends GuildMemberAddEvent {
  final String roleId;

  _AutoRole(this.roleId);

  @override
  Future<void> handle(Member member, Guild guild) =>
      member.roles.add(roleId, reason: 'auto-role');
}

final class _BanOnJoin extends GuildMemberAddEvent {
  @override
  Future<void> handle(Member member, Guild guild) => member.ban(reason: 'raid');
}

Future<int> _status(String endpoint) async {
  final response = await ioc.resolve<DataStoreContract>().client.get<dynamic>(
    Request.json(endpoint: endpoint),
  );
  return response.statusCode;
}

void main() {
  late TestBot bot;
  late TestUser user;
  late TestGuild guild;

  setUp(() async {
    bot = await TestBot.create();
    user = TestUserBuilder().withUsername('alice').build();
    guild = TestGuildBuilder().withName('Mineral HQ').build();
  });

  tearDown(() => bot.dispose());

  group('REST answers', () {
    late TestRole role;
    late TestChannel channel;

    setUp(() {
      role = TestRoleBuilder().withName('Member').ofGuild(guild).build();
      channel = TestChannelBuilder().ofGuild(guild).build();
      bot.dataStore.seed(
        users: [user],
        guilds: [guild],
        roles: [role],
        channels: [channel],
        members: [TestMemberBuilder().ofGuild(guild).withUser(user).build()],
      );
    });

    test('seeded ids answer 200', () async {
      expect(await _status('/guilds/${guild.id}'), 200);
      expect(await _status('/guilds/${guild.id}/members/${user.id}'), 200);
      expect(await _status('/guilds/${guild.id}/roles/${role.id}'), 200);
      expect(await _status('/channels/${channel.id}'), 200);
      expect(await _status('/users/${user.id}'), 200);
    });

    test('unseeded ids answer 404', () async {
      const unknown = '999999999999999999';

      expect(await _status('/guilds/$unknown'), 404);
      expect(await _status('/guilds/${guild.id}/members/$unknown'), 404);
      expect(await _status('/guilds/${guild.id}/roles/$unknown'), 404);
      expect(await _status('/channels/$unknown'), 404);
      expect(await _status('/users/$unknown'), 404);
    });

    test('a guild lists its seeded roles, channels and members', () async {
      final client = ioc.resolve<DataStoreContract>().client;

      final roles = await client.get<List<dynamic>>(
        Request.json(endpoint: '/guilds/${guild.id}/roles'),
      );
      final channels = await client.get<List<dynamic>>(
        Request.json(endpoint: '/guilds/${guild.id}/channels'),
      );
      final guildBody = await client.get<Map<String, dynamic>>(
        Request.json(endpoint: '/guilds/${guild.id}'),
      );

      expect(roles.body.map((r) => (r as Map)['id']), [role.id]);
      expect(channels.body.map((c) => (c as Map)['id']), [channel.id]);
      expect((guildBody.body['roles'] as List).single['id'], role.id);
      expect(guildBody.body['name'], 'Mineral HQ');
    });

    test('an unknown list route answers an empty list', () async {
      final response = await ioc
          .resolve<DataStoreContract>()
          .client
          .get<List<dynamic>>(
            Request.json(endpoint: '/channels/${channel.id}/messages'),
          );

      expect(response.statusCode, 200);
      expect(response.body, isEmpty);
    });

    test('a sent message echoes its components', () async {
      final components = MessageBuilder.text('hello').build();
      final response = await ioc
          .resolve<DataStoreContract>()
          .client
          .post<Map<String, dynamic>>(
            Request.json(
              endpoint: '/channels/${channel.id}/messages',
              body: {'components': components},
            ),
          );

      expect(response.body['components'], components);
    });
  });

  group('recorded actions update the seeded data', () {
    test('a role assigned by a real handler shows on the member', () async {
      final role = TestRoleBuilder().withName('Member').ofGuild(guild).build();
      final member = TestMemberBuilder().ofGuild(guild).withUser(user).build();
      bot.dataStore.seed(guilds: [guild], roles: [role], members: [member]);
      bot.client.register<_AutoRole>(() => _AutoRole(role.id));

      await bot.simulateMemberJoin(member: member, guild: guild);

      expect(bot.errors, isEmpty);
      expect(bot.dataStore.member(user.id, in_: guild).roles, contains(role));
    });

    test('a member banned by a real handler leaves the seeded data', () async {
      final member = TestMemberBuilder().ofGuild(guild).withUser(user).build();
      bot.dataStore.seed(guilds: [guild], members: [member]);
      bot.client.register<_BanOnJoin>(_BanOnJoin.new);

      await bot.simulateMemberJoin(member: member, guild: guild);

      expect(bot.errors, isEmpty);
      expect(bot.actions.bans, contains(isMemberBanned(memberId: user.id)));
      expect(bot.dataStore.members(in_: guild), isEmpty);
      expect(await _status('/guilds/${guild.id}/members/${user.id}'), 404);
    });
  });

  group('errors', () {
    test('an interaction the dispatcher cannot build throws', () async {
      bot.client.register<_Ping>(_Ping.new);

      await expectLater(
        bot.simulateGateway('INTERACTION_CREATE', {
          'id': '1100000000000000900',
          'application_id': '1000000000000000001',
          'type': 2,
          'token': 'token',
          'version': 1,
          'channel_id': '1100000000000000901',
          'data': {'id': '1100000000000000902', 'name': 'ping', 'type': 1},
        }),
        throwsStateError,
      );
      expect(bot.actions.interactionReplies, isEmpty);
    });

    test(
      'a bot that sets onCommandError receives the failure itself',
      () async {
        final failures = <CommandFailure>[];
        bot.client
          ..onCommandError = failures.add
          ..register<_Boom>(_Boom.new);

        await bot.simulateCommand('boom', invokedBy: user);

        expect(failures.single.commandName, 'boom');
        expect(bot.errors, isEmpty);
      },
    );
  });
}
