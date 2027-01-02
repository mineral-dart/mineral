import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

import 'support/run_command.dart';

void main() {
  late TestBot bot;
  late TestGuild guild;
  late TestMember target;

  setUp(() async {
    bot = await TestBot.create();
    guild = TestGuildBuilder().build();
    target = TestMemberBuilder().ofGuild(guild).build();
    bot.dataStore.seed(guilds: [guild], members: [target]);
  });

  tearDown(() => bot.dispose());

  Future<Response<T>> call<T>(
    String method,
    String endpoint, [
    Map<String, dynamic>? body,
  ]) {
    final client = ioc.resolve<DataStoreContract>().client;
    final request = Request.json(endpoint: endpoint, body: body);
    return switch (method) {
      'GET' => client.get<T>(request),
      'POST' => client.post<T>(request),
      'PUT' => client.put<T>(request),
      _ => client.delete<T>(request),
    };
  }

  Future<void> rest(
    String method,
    String endpoint, [
    Map<String, dynamic>? body,
  ]) async {
    final bucket = bot.client.rest.requestBucket;
    final request = Request.json(endpoint: endpoint, body: body);
    switch (method) {
      case 'POST':
        await bucket.post<Map<String, dynamic>>(request);
      case 'PUT':
        await bucket.put<Map<String, dynamic>>(request);
      default:
        await bucket.delete<Map<String, dynamic>>(request);
    }
  }

  test('member.kick is recorded and removes the seeded member', () async {
    await runInGuild(bot, guild, (ctx) async {
      final member = await (await ctx.resolveServer()).members.get(target.id);
      await member!.kick(reason: 'spam');
    });

    expect(
      bot.actions.kicks,
      contains(isMemberKicked(memberId: target.id, reason: 'spam')),
    );
    expect(bot.actions.kicks.single.guildId, guild.id);
    expect(bot.dataStore.members(in_: guild), isEmpty);
  });

  test('a kick of a stranger is recorded too', () async {
    await rest('DELETE', '/guilds/${guild.id}/members/42');

    expect(bot.actions.kicks, contains(isMemberKicked(memberId: '42')));
  });

  test('unban is recorded', () async {
    await rest('DELETE', '/guilds/${guild.id}/bans/${target.id}');

    expect(bot.actions.unbans, contains(isMemberUnbanned(memberId: target.id)));
    expect(bot.actions.unbans.single.guildId, guild.id);
  });

  test('bulk-ban records one ban per id and answers like Discord', () async {
    final response = await call<Map<String, dynamic>>(
      'POST',
      '/guilds/${guild.id}/bulk-ban',
      {
        'user_ids': ['1', '2'],
        'delete_message_seconds': 3600,
      },
    );

    expect(bot.actions.bans.map((b) => b.memberId), ['1', '2']);
    expect(bot.actions.bans.first.deleteSince, const Duration(hours: 1));
    expect(response.body, {
      'banned_users': ['1', '2'],
      'failed_users': <dynamic>[],
    });
  });

  group('ban list', () {
    test('lists the bans still in force', () async {
      await rest('PUT', '/guilds/${guild.id}/bans/1');
      await rest('PUT', '/guilds/${guild.id}/bans/2');
      await rest('DELETE', '/guilds/${guild.id}/bans/1');

      final response = await call<List<dynamic>>(
        'GET',
        '/guilds/${guild.id}/bans',
      );

      expect(response.body, hasLength(1));
      final ban = response.body.single as Map;
      expect((ban['user'] as Map)['id'], '2');
      expect(ban['reason'], isNull);
    });

    test('a seeded banned user keeps their profile and the reason', () async {
      await runInGuild(bot, guild, (ctx) async {
        final member = await (await ctx.resolveServer()).members.get(target.id);
        await member!.ban(reason: 'raid');
      });

      final response = await call<Map<String, dynamic>>(
        'GET',
        '/guilds/${guild.id}/bans/${target.id}',
      );

      expect(response.statusCode, 200);
      expect(response.body['reason'], 'raid');
      expect((response.body['user'] as Map)['username'], target.user.username);
    });

    test('an unknown ban answers 404 with code 10026', () async {
      final response = await call<Map<String, dynamic>>(
        'GET',
        '/guilds/${guild.id}/bans/7',
      );

      expect(response.statusCode, 404);
      expect(response.body, {'message': 'Unknown Ban', 'code': 10026});
    });

    test('an unbanned user is unknown again', () async {
      await rest('PUT', '/guilds/${guild.id}/bans/7');
      await rest('DELETE', '/guilds/${guild.id}/bans/7');

      final response = await call<Map<String, dynamic>>(
        'GET',
        '/guilds/${guild.id}/bans/7',
      );

      expect(response.statusCode, 404);
    });
  });

  test('bulk-delete records one deletion per message', () async {
    await rest('POST', '/channels/9/messages/bulk-delete', {
      'messages': ['10', '11'],
    });

    expect(
      bot.actions.messageDeletions.map((m) => (m.channelId, m.messageId)),
      [('9', '10'), ('9', '11')],
    );
  });

  test('unknown routes still answer 200', () async {
    final response = await call<Map<String, dynamic>>('GET', '/gateway');

    expect(response.statusCode, 200);
  });
}
