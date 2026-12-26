import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral_test/mineral_test.dart' hide ChannelBuilder;
import 'package:test/test.dart';

import 'support/run_command.dart';

void main() {
  late TestBot bot;
  late TestGuild guild;
  late TestChannel existing;

  setUp(() async {
    bot = await TestBot.create();
    guild = TestGuildBuilder().build();
    existing = TestChannelBuilder().ofGuild(guild).withName('general').build();
    bot.dataStore.seed(guilds: [guild], channels: [existing]);
  });

  tearDown(() => bot.dispose());

  Future<Response<T>> raw<T>(String method, String endpoint) {
    final client = ioc.resolve<DataStoreContract>().client;
    final request = Request.json(endpoint: endpoint);
    return method == 'GET' ? client.get<T>(request) : client.delete<T>(request);
  }

  Future<void> rest(
    String method,
    String endpoint, [
    Map<String, dynamic>? body,
  ]) async {
    final bucket = bot.client.rest.requestBucket;
    final request = Request.json(endpoint: endpoint, body: body);
    switch (method) {
      case 'PUT':
        await bucket.put<Map<String, dynamic>>(request);
      case 'PATCH':
        await bucket.patch<Map<String, dynamic>>(request);
      default:
        await bucket.delete<Map<String, dynamic>>(request);
    }
  }

  Future<GuildTextChannel> createTicket(GuildCommandContext ctx) {
    final builder = ChannelBuilder.text()
      ..setName('ticket-42')
      ..setTopic('Help')
      ..setParentId('555')
      ..addPermissionOverwrite(
        ChannelPermissionOverwrite(
          id: '777',
          type: ChannelPermissionOverwriteType.member,
          allow: [Permission.viewChannel],
          deny: [Permission.sendMessages],
        ),
      );
    return ctx.guild.channels.create<GuildTextChannel>(
      builder,
      reason: 'ticket',
    );
  }

  group('creation', () {
    test('returns a usable channel and records the creation', () async {
      late GuildTextChannel created;
      await runInGuild(bot, guild, (ctx) async {
        created = await createTicket(ctx);
        await created.send(MessageBuilder.text('welcome'));
      });

      expect(created.name, 'ticket-42');
      expect(created.categoryId?.value, '555');
      expect(
        bot.actions.channelCreations,
        contains(
          isChannelCreated(
            name: 'ticket-42',
            type: 0,
            parentId: '555',
            reason: 'ticket',
          ),
        ),
      );
      final action = bot.actions.channelCreations.single;
      expect(action.guildId, guild.id);
      expect(action.channelId, created.id.value);
      expect(action.permissionOverwrites.single['id'], '777');
      expect(
        bot.actions.sentMessages,
        contains(
          isMessageSent(channelId: created.id.value, content: 'welcome'),
        ),
      );
    });

    test('the channel can be fetched and listed afterwards', () async {
      late GuildTextChannel created;
      await runInGuild(
        bot,
        guild,
        (ctx) async => created = await createTicket(ctx),
      );

      final one = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${created.id.value}',
      );
      final all = await raw<List<dynamic>>(
        'GET',
        '/guilds/${guild.id}/channels',
      );

      expect(one.statusCode, 200);
      expect(one.body['name'], 'ticket-42');
      expect(one.body['guild_id'], guild.id);
      expect(
        all.body.map((c) => (c as Map)['id']),
        containsAll([existing.id, created.id.value]),
      );
    });
  });

  group('update', () {
    test('is recorded and merged into the stored channel', () async {
      await rest('PATCH', '/channels/${existing.id}', {'name': 'renamed'});

      expect(bot.actions.channelUpdates.single.channelId, existing.id);
      expect(bot.actions.channelUpdates.single.changes, {'name': 'renamed'});
      final stored = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${existing.id}',
      );
      expect(stored.body['name'], 'renamed');
      expect(stored.body['id'], existing.id);
    });

    test('an unknown channel answers 404 with code 10003', () async {
      final client = ioc.resolve<DataStoreContract>().client;

      final response = await client.patch<Map<String, dynamic>>(
        Request.json(endpoint: '/channels/1', body: {'name': 'x'}),
      );

      expect(response.statusCode, 404);
      expect(response.body['code'], 10003);
      expect(bot.actions.channelUpdates, isEmpty);
    });
  });

  group('deletion', () {
    test('is recorded and removes the channel', () async {
      await runInGuild(bot, guild, (ctx) async {
        final channel = await ctx.guild.channels.get<GuildTextChannel>(
          existing.id,
        );
        await channel!.delete(reason: 'done');
      });

      expect(
        bot.actions.channelDeletions,
        contains(isChannelDeleted(channelId: existing.id, reason: 'done')),
      );
      final response = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${existing.id}',
      );
      expect(response.statusCode, 404);
    });
  });

  group('permission overwrites', () {
    test('set and removal are recorded and kept on the channel', () async {
      await rest('PUT', '/channels/${existing.id}/permissions/777', {
        'type': 1,
        'allow': '1024',
        'deny': '2048',
      });

      var stored = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${existing.id}',
      );
      expect(stored.body['permission_overwrites'], [
        {'id': '777', 'type': 1, 'allow': '1024', 'deny': '2048'},
      ]);

      await rest('DELETE', '/channels/${existing.id}/permissions/777');

      stored = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${existing.id}',
      );
      expect(stored.body['permission_overwrites'], isEmpty);
      final changes = bot.actions.channelPermissionChanges;
      expect(changes, hasLength(2));
      final set = changes.first as ChannelPermissionSet;
      expect(
        (set.targetId, set.type, set.allow, set.deny),
        ('777', 1, '1024', '2048'),
      );
      expect(changes.last, isA<ChannelPermissionRemoved>());
      expect((changes.last as ChannelPermissionRemoved).targetId, '777');
    });

    test('setting a target twice keeps one overwrite', () async {
      for (final allow in ['1', '2']) {
        await rest('PUT', '/channels/${existing.id}/permissions/777', {
          'type': 0,
          'allow': allow,
          'deny': '0',
        });
      }

      final stored = await raw<Map<String, dynamic>>(
        'GET',
        '/channels/${existing.id}',
      );
      expect(stored.body['permission_overwrites'], hasLength(1));
      expect(
        (stored.body['permission_overwrites'] as List).single['allow'],
        '2',
      );
    });
  });

  test('thread members are recorded', () async {
    await rest('PUT', '/channels/9/thread-members/5');
    await rest('DELETE', '/channels/9/thread-members/6');

    final changes = bot.actions.threadMemberChanges;
    expect(changes.first, isA<ThreadMemberAdded>());
    expect(changes.last, isA<ThreadMemberRemoved>());
    expect(changes.map((c) => (c.channelId, c.userId)), [
      ('9', '5'),
      ('9', '6'),
    ]);
  });

  group('update message callback', () {
    test('type 7 is a reply flagged as update', () async {
      final user = TestUserBuilder().build();
      bot.client.register<_Updater>(_Updater.new);

      await bot.simulateButton('refresh', clickedBy: user, in_: guild);

      expect(bot.actions.interactionReplies.single.isUpdate, isTrue);
      expect(bot.actions.interactionReplies.single.content, 'refreshed');
    });

    test('a plain reply is not an update', () async {
      expect(
        const InteractionReply(
          interactionId: '1',
          token: 't',
          content: null,
          ephemeral: false,
          components: [],
        ).isUpdate,
        isFalse,
      );
    });
  });
}

final class _Updater extends GuildButtonClickEvent {
  @override
  String? get customId => 'refresh';

  @override
  Future<void> handle(GuildButtonContext ctx) async {
    await ioc
        .resolve<DataStoreContract>()
        .requestBucket
        .post<Map<String, dynamic>>(
          Request.json(
            endpoint: '/interactions/${ctx.id.value}/${ctx.token}/callback',
            body: {
              'type': 7,
              'data': {
                'flags': 1 << 15,
                'components': [
                  {'type': 10, 'content': 'refreshed'},
                ],
              },
            },
          ),
        );
  }
}
