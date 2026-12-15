import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _WhoAmI implements CommandDeclaration {
  String? nickname;

  Future<void> handle(GuildCommandContext ctx, CommandOptions options) async {
    nickname = ctx.member.nickname;
    await ctx.interaction.reply(builder: MessageBuilder.text('ok'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('whoami')
      ..setDescription('Who am I')
      ..setHandle(handle);
  }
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

  test(
    'what a simulator provides on its own stays out of bot.dataStore',
    () async {
      bot.client.register<_WhoAmI>(_WhoAmI.new);

      await bot.simulateCommand('whoami', invokedBy: user, in_: guild);

      expect(bot.actions.interactionReplies, hasLength(1));
      expect(bot.dataStore.members(in_: guild), isEmpty);
      expect(bot.dataStore.guild(guild.id), isNull);
      expect(bot.dataStore.user(user.id), isNull);
      expect(() => bot.dataStore.member(user.id, in_: guild), throwsStateError);
    },
  );

  test('a seeded member is the one the handler receives', () async {
    final command = _WhoAmI();
    bot.client.register<_WhoAmI>(() => command);
    bot.dataStore.seed(
      guilds: [guild],
      members: [
        TestMemberBuilder()
            .ofGuild(guild)
            .withUser(user)
            .withNickname('Ally')
            .build(),
      ],
    );

    await bot.simulateCommand('whoami', invokedBy: user, in_: guild);

    expect(command.nickname, 'Ally');
    expect(bot.dataStore.members(in_: guild), hasLength(1));
  });

  test(
    'seeding after a simulation replaces what the simulator provided',
    () async {
      final command = _WhoAmI();
      bot.client.register<_WhoAmI>(() => command);

      await bot.simulateCommand('whoami', invokedBy: user, in_: guild);
      expect(command.nickname, isNull);

      bot.dataStore.seed(
        members: [
          TestMemberBuilder()
              .ofGuild(guild)
              .withUser(user)
              .withNickname('Ally')
              .build(),
        ],
      );
      await bot.simulateCommand('whoami', invokedBy: user, in_: guild);

      expect(command.nickname, 'Ally');
      expect(bot.dataStore.member(user.id, in_: guild).nickname, 'Ally');
    },
  );
}
