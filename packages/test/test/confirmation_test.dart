import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Close implements CommandDeclaration {
  bool? confirmed;

  Future<void> handle(CommandContext ctx, CommandOptions options) async {
    confirmed = await ctx.interaction.confirm(
      builder: MessageBuilder.text('Close the ticket?'),
    );
    await ctx.interaction.editReply(
      builder: MessageBuilder.text(confirmed! ? 'closed' : 'kept'),
    );
  }

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('close')
    ..setDescription('Close the ticket')
    ..setHandle(handle);
}

void main() {
  late TestBot bot;
  late _Close command;
  final user = TestUserBuilder().build();

  setUp(() async {
    bot = await TestBot.create();
    command = _Close();
    bot.client.register<_Close>(() => command);
  });

  tearDown(() => bot.dispose());

  for (final confirmed in [true, false]) {
    test('the handler goes on after the click ($confirmed)', () async {
      final simulation = bot.simulateCommand('close', invokedBy: user);
      await bot.simulateConfirmation(confirmed: confirmed);
      await simulation;

      expect(bot.errors, isEmpty);
      expect(command.confirmed, confirmed);
      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'Close the ticket?')),
      );
      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: confirmed ? 'closed' : 'kept')),
      );
    });
  }

  test('fails when no handler asks a question', () {
    expect(bot.simulateConfirmation(confirmed: true), throwsStateError);
  });
}
