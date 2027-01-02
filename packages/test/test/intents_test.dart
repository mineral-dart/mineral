import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Wait implements CommandDeclaration {
  Future<void> handle(CommandContext ctx, CommandOptions options) async {
    await ctx.waitForMessage(timeout: const Duration(milliseconds: 10));
  }

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('wait')
    ..setDescription('Waits for a message')
    ..setHandle(handle);
}

final class _Ping implements CommandDeclaration {
  Future<void> handle(CommandContext ctx, CommandOptions options) =>
      ctx.interaction.reply(builder: MessageBuilder.text('pong'));

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('ping')
    ..setDescription('Replies pong')
    ..setHandle(handle);
}

final class _Join extends GuildMemberAddEvent {
  int calls = 0;

  @override
  Future<void> handle(Guild guild, Member member) async => calls++;
}

Matcher _missing(String event, String intent) => throwsA(
  isA<StateError>().having(
    (e) => e.message,
    'message',
    allOf(contains(event), contains(intent)),
  ),
);

void main() {
  final user = TestUserBuilder().build();
  final guild = TestGuildBuilder().build();

  test('a message without guildMessages never reaches the bot', () async {
    final bot = await TestBot.create(intents: Intent.guilds);
    addTearDown(bot.dispose);

    await expectLater(
      bot.simulateMessage('hi', from: user, in_: guild),
      _missing('guildMessageCreate', 'Intent.guildMessages'),
    );
  });

  test('a direct message needs directMessages', () async {
    final bot = await TestBot.create(intents: Intent.guildMessages);
    addTearDown(bot.dispose);

    await expectLater(
      bot.simulateMessage('hi', from: user),
      _missing('privateMessageCreate', 'Intent.directMessages'),
    );
  });

  test('a member join without guildMembers never reaches the bot', () async {
    final bot = await TestBot.create(intents: Intent.guilds);
    addTearDown(bot.dispose);
    final join = _Join();
    bot.client.register<_Join>(() => join);
    final member = TestMemberBuilder().ofGuild(guild).build();

    await expectLater(
      bot.simulateMemberJoin(member: member, guild: guild),
      _missing('guildMemberAdd', 'Intent.guildMembers'),
    );
    expect(join.calls, 0);
  });

  test('simulateGateway checks the intent of the event', () async {
    final bot = await TestBot.create(intents: Intent.guilds);
    addTearDown(bot.dispose);

    await expectLater(
      bot.simulateGateway('GUILD_BAN_ADD', {}),
      _missing('guildBanAdd', 'Intent.guildModeration'),
    );
  });

  test('an event with its intent is sent', () async {
    final bot = await TestBot.create(intents: Intent.guildMessages);
    addTearDown(bot.dispose);

    await bot.simulateMessage('hi', from: user, in_: guild);
  });

  test('an interaction needs no intent', () async {
    final bot = await TestBot.create(intents: 0);
    addTearDown(bot.dispose);
    bot.client.register<_Ping>(_Ping.new);

    await bot.simulateCommand('ping', invokedBy: user, in_: guild);

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'pong')),
    );
  });

  test('waitForMessage sees the configured intents', () async {
    final bot = await TestBot.create(intents: Intent.guilds);
    addTearDown(bot.dispose);
    bot.client.register<_Wait>(_Wait.new);

    await bot.simulateCommand('wait', invokedBy: user, in_: guild);

    expect('${bot.errors.single.error}', contains('Intent.guildMessages'));
  });

  test('every intent is on by default', () async {
    final bot = await TestBot.create();
    addTearDown(bot.dispose);

    await bot.simulateMessage('hi', from: user, in_: guild);
  });
}
