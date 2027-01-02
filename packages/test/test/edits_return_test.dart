import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

import 'support/run_command.dart';

void main() {
  late TestBot bot;
  final guild = TestGuildBuilder().build();
  final channel = TestChannelBuilder()
      .ofGuild(guild)
      .withName('general')
      .build();
  final role = TestRoleBuilder().ofGuild(guild).withName('crew').build();
  final target = TestMemberBuilder()
      .ofGuild(guild)
      .withRole(role)
      .withNickname('Ally')
      .build();

  setUp(() async {
    bot = await TestBot.create();
    bot.dataStore.seed(
      guilds: [guild],
      roles: [role],
      channels: [channel],
      members: [target],
    );
  });

  tearDown(() => bot.dispose());

  test('a channel setter returns the renamed channel', () async {
    late GuildTextChannel renamed;
    late GuildTextChannel original;
    await runInGuild(bot, guild, (ctx) async {
      original = (await (await ctx.resolveGuild()).channels
          .get<GuildTextChannel>(channel.id))!;
      renamed = await original.setName('x');
    });

    expect(renamed.name, 'x');
    expect(original.name, 'general');
  });

  test('a channel setter specific to its type returns that type', () async {
    late GuildTextChannel edited;
    await runInGuild(bot, guild, (ctx) async {
      final text = (await (await ctx.resolveGuild()).channels
          .get<GuildTextChannel>(channel.id))!;
      edited = await text.setDescription('topic');
    });

    expect(edited.description, 'topic');
  });

  test('update returns the channel of the new type', () async {
    late GuildChannel edited;
    await runInGuild(bot, guild, (ctx) async {
      final text = (await (await ctx.resolveGuild()).channels
          .get<GuildTextChannel>(channel.id))!;
      edited = await text.update(ChannelBuilder(.guildAnnouncement));
    });

    expect(edited, isA<GuildAnnouncementChannel>());
  });

  test('a role setter returns the renamed role', () async {
    late Role renamed;
    await runInGuild(bot, guild, (ctx) async {
      final current = await (await ctx.resolveGuild()).roles.get(role.id);
      renamed = await current!.setName('captains');
    });

    expect(renamed.name, 'captains');
    expect(renamed.id.value, role.id);
  });

  test('a guild setter returns the renamed guild', () async {
    late Guild renamed;
    await runInGuild(bot, guild, (ctx) async {
      renamed = await (await ctx.resolveGuild()).setName('New name');
    });

    expect(renamed.name, 'New name');
    expect(renamed.id.value, guild.id);
  });

  test('a member edit returns the edited member', () async {
    late Member edited;
    await runInGuild(bot, guild, (ctx) async {
      final member = await (await ctx.resolveGuild()).members.get(target.id);
      edited = await member!.setNickname('Bob');
    });

    expect(edited.nickname, 'Bob');
    expect(edited.id.value, target.id);
  });
}
