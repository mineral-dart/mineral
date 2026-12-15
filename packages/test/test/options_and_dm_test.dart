import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Inspect implements CommandDeclaration {
  Member? target;
  Role? role;
  Channel? channel;
  int? amount;
  double? ratio;
  bool? silent;

  Future<void> handle(GuildCommandContext ctx, CommandOptions options) async {
    target = options.require<Member>('target');
    role = options.require<Role>('role');
    channel = options.require<Channel>('channel');
    amount = options.require<int>('amount');
    ratio = options.require<double>('ratio');
    silent = options.require<bool>('silent');
    await ctx.interaction.reply(builder: MessageBuilder.text('ok'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('inspect')
      ..setDescription('Inspect options')
      ..addOption(
        Option.user(name: 'target', description: 'Who', required: true),
      )
      ..addOption(
        Option.role(name: 'role', description: 'Which role', required: true),
      )
      ..addOption(
        Option.channel(name: 'channel', description: 'Where', required: true),
      )
      ..addOption(
        Option.integer(name: 'amount', description: 'How many', required: true),
      )
      ..addOption(
        Option.double(name: 'ratio', description: 'How much', required: true),
      )
      ..addOption(
        Option.boolean(name: 'silent', description: 'Quiet', required: true),
      )
      ..setHandle(handle);
  }
}

final class _DmButton extends PrivateButtonClickEvent {
  String? clickedBy;

  @override
  String? get customId => 'dm_button';

  @override
  Future<void> handle(PrivateButtonContext ctx) async {
    clickedBy = ctx.authorId?.value;
    await ctx.interaction.reply(builder: MessageBuilder.text('dm ok'));
  }
}

final class _DmModal extends PrivateModalSubmitEvent<Map<String, String>> {
  String? submittedBy;

  @override
  String? get customId => 'dm_modal';

  @override
  Future<void> handle(PrivateModalContext ctx, Map<String, String> data) async {
    submittedBy = ctx.user.username;
    await ctx.interaction.reply(
      builder: MessageBuilder.text('got ${data['subject']}'),
    );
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

  test('entity options reach the handler as Mineral entities', () async {
    final command = _Inspect();
    bot.client.register<_Inspect>(() => command);
    final target = TestUserBuilder().withUsername('bob').build();
    final role = TestRoleBuilder().withName('Member').ofGuild(guild).build();
    final channel = TestChannelBuilder()
        .ofGuild(guild)
        .withName('announcements')
        .build();

    await bot.simulateCommand(
      'inspect',
      options: {
        'target': target,
        'role': role,
        'channel': channel,
        'amount': 3,
        'ratio': 0.5,
        'silent': true,
      },
      invokedBy: user,
      in_: guild,
    );

    expect(bot.errors, isEmpty);
    expect(command.target?.username, 'bob');
    expect(command.role?.name, 'Member');
    expect(command.channel?.id.value, channel.id);
    expect(command.amount, 3);
    expect(command.ratio, 0.5);
    expect(command.silent, isTrue);
  });

  test('a TestMember option reaches the handler as that member', () async {
    final command = _Inspect();
    bot.client.register<_Inspect>(() => command);
    final role = TestRoleBuilder().withName('Member').ofGuild(guild).build();
    final channel = TestChannelBuilder().ofGuild(guild).build();
    final target = TestMemberBuilder()
        .ofGuild(guild)
        .withUser(TestUserBuilder().withUsername('bob').build())
        .withNickname('Bobby')
        .build();

    await bot.simulateCommand(
      'inspect',
      options: {
        'target': target,
        'role': role,
        'channel': channel,
        'amount': 1,
        'ratio': 1.5,
        'silent': false,
      },
      invokedBy: user,
      in_: guild,
    );

    expect(bot.errors, isEmpty);
    expect(command.target?.nickname, 'Bobby');
  });

  test('without a guild, a button click reaches the private event', () async {
    final event = _DmButton();
    bot.client.register<_DmButton>(() => event);

    await bot.simulateButton('dm_button', clickedBy: user);

    expect(bot.errors, isEmpty);
    expect(event.clickedBy, user.id);
    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'dm ok')),
    );
  });

  test('without a guild, a modal submit reaches the private event', () async {
    final event = _DmModal();
    bot.client.register<_DmModal>(() => event);

    await bot.simulateModalSubmit(
      'dm_modal',
      fields: {'subject': 'hello'},
      submittedBy: user,
    );

    expect(bot.errors, isEmpty);
    expect(event.submittedBy, 'alice');
    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'got hello')),
    );
  });
}
