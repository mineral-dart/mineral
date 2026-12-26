import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Command implements CommandDeclaration {
  final Future<void> Function(GlobalCommandContext ctx) run;

  _Command(this.run);

  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) =>
      run(ctx);

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('report')
    ..setDescription('Builds a report')
    ..setHandle(handle);
}

final class _Confirm implements InteractiveButton {
  bool clicked = false;

  @override
  String get customId => 'confirm';

  @override
  Button build() => Button.primary('confirm', label: 'Confirm');

  @override
  Future<void> handle(ButtonContext ctx) async => clicked = true;
}

final class _GuildClick extends GuildButtonClickEvent {
  @override
  String? get customId => 'confirm';

  @override
  Future<void> handle(GuildButtonContext ctx) async {}
}

final class _LightModal extends OnModalSubmitListener {
  bool submitted = false;

  @override
  String get customId => 'feedback';

  @override
  void handle(ModalSubmission submission) => submitted = true;
}

Matcher _throwsNoHandler(String message) => throwsA(
  isA<StateError>().having((e) => e.message, 'message', contains(message)),
);

void main() {
  late TestBot bot;
  final user = TestUserBuilder().build();
  final guild = TestGuildBuilder().build();

  setUp(() async => bot = await TestBot.create());
  tearDown(() => bot.dispose());

  group('an interaction nobody handles', () {
    test('a command throws with the registered names', () async {
      bot.client.register<_Command>(() => _Command((_) async {}));

      await expectLater(
        bot.simulateCommand('reports', invokedBy: user),
        _throwsNoHandler(
          'No handler for command "reports". Registered commands: report.',
        ),
      );
    });

    test('a button and a modal throw', () async {
      await expectLater(
        bot.simulateButton('confirm', clickedBy: user),
        _throwsNoHandler('No handler for button "confirm" in a DM'),
      );
      await expectLater(
        bot.simulateModalSubmit('feedback', submittedBy: user, in_: guild),
        _throwsNoHandler('No handler for modal "feedback" in a guild'),
      );
    });

    test('a guild button clicked in a DM throws', () async {
      bot.client.register<_GuildClick>(_GuildClick.new);

      await bot.simulateButton('confirm', clickedBy: user, in_: guild);
      await expectLater(
        bot.simulateButton('confirm', clickedBy: user),
        _throwsNoHandler('pass in_:'),
      );
    });

    test('a component or a lightweight listener is enough', () async {
      final button = _Confirm();
      final modal = _LightModal();
      bot.client.register<_Confirm>(() => button);
      bot.events.register(modal);

      await bot.simulateButton('confirm', clickedBy: user);
      await bot.simulateModalSubmit('feedback', submittedBy: user);

      expect(button.clicked, isTrue);
      expect(modal.submitted, isTrue);
    });
  });

  group('a deferred reply', () {
    test('wait then editReply is recorded', () async {
      bot.client.register<_Command>(
        () => _Command((ctx) async {
          await ctx.interaction.wait();
          await ctx.interaction.editReply(builder: MessageBuilder.text('done'));
        }),
      );

      await bot.simulateCommand('report', invokedBy: user);

      expect(bot.errors, isEmpty);
      final [deferral, reply] = bot.actions.interactionReplies;
      expect(deferral.content, isNull);
      expect(reply.content, 'done');
      expect(reply.ephemeral, isTrue);
      expect(reply.interactionId, deferral.interactionId);
    });

    test('a followup can be sent, edited and deleted', () async {
      bot.client.register<_Command>(
        () => _Command((ctx) async {
          await ctx.interaction.reply(builder: MessageBuilder.text('one'));
          await ctx.interaction.followup(builder: MessageBuilder.text('two'));
          await ctx.interaction.editFollowup(
            builder: MessageBuilder.text('three'),
          );
          await ctx.interaction.deleteFollowup();
        }),
      );

      await bot.simulateCommand('report', invokedBy: user);

      expect(bot.errors, isEmpty);
      expect(bot.actions.interactionReplies.map((e) => e.content), [
        'one',
        'two',
        'three',
      ]);
    });
  });
}
