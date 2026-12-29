import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Setup implements CommandDeclaration {
  final List<String> steps = [];

  Future<void> handle(CommandContext ctx, CommandOptions options) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('Name?'));
    final name = await ctx.waitForMessage();
    steps.add('name: ${name?.content}');

    final size = await ctx.waitForSelect<String>('setup:size');
    steps.add('size: ${size?.values.single}');

    final click = await ctx.waitForButton('setup:{choice}');
    steps.add('click: ${click?.customId}');
    await click?.interaction.update(builder: MessageBuilder.text('Saved'));
  }

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('setup')
    ..setDescription('Set up an event')
    ..setHandle(handle);
}

void main() {
  late TestBot bot;
  late _Setup command;
  final user = TestUserBuilder().build();
  final guild = TestGuildBuilder().build();

  setUp(() async {
    bot = await TestBot.create();
    command = _Setup();
    bot.client.register<_Setup>(() => command);
  });

  tearDown(() => bot.dispose());

  for (final (place, in_) in [('a guild', guild), ('a DM', null)]) {
    test('a wizard goes step by step in $place', () async {
      await bot.simulateCommand('setup', invokedBy: user, in_: in_);
      expect(command.steps, isEmpty);

      await bot.simulateMessage('Party', from: user, in_: in_);
      expect(command.steps, ['name: Party']);

      await bot.simulateSelect(
        'setup:size',
        selectedBy: user,
        values: ['large'],
        in_: in_,
      );
      expect(command.steps.last, 'size: large');

      await bot.simulateButton('setup:ok', clickedBy: user, in_: in_);
      expect(command.steps.last, 'click: setup:ok');
      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'Saved')),
      );
      expect(bot.errors, isEmpty);
    });
  }

  test('a click nobody waits for still fails', () async {
    await bot.simulateCommand('setup', invokedBy: user, in_: guild);

    await expectLater(
      bot.simulateButton('setup:ok', clickedBy: user, in_: guild),
      throwsStateError,
    );
  });

  test('a message reaches the handlers of the event', () async {
    final received = <String?>[];
    bot.client.events.guild.messageCreate(
      (message) => received.add('${message.authorName}: ${message.content}'),
    );

    await bot.simulateMessage('hello', from: user, in_: guild);

    expect(received, ['${user.username}: hello']);
  });
}
