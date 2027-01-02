import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart'
    hide ChannelBuilder, MemberBuilder;
import 'package:test/test.dart';

final _handled = <String>[];

final class _Refuse() implements Guard {
  @override
  MessageBuilder? check(GuardedInteraction interaction) =>
      MessageBuilder.text('${interaction.name} refused');
}

final class _Fail() implements Guard {
  @override
  MessageBuilder? check(GuardedInteraction interaction) =>
      throw StateError('guard failed');
}

final class _BanButton(final List<Guard> _guards)
    extends GuildButtonClickEvent
    implements Guarded {
  int reads = 0;

  @override
  String? get customId => 'ban';

  @override
  List<Guard> get guards {
    reads++;
    return _guards;
  }

  @override
  void handle(GuildButtonContext ctx) => _handled.add('button');
}

final class _ReportModal extends GuildModalSubmitEvent<dynamic>
    implements Guarded {
  @override
  String? get customId => 'report';

  @override
  List<Guard> get guards => [_Refuse()];

  @override
  void handle(GuildModalContext ctx, dynamic data) => _handled.add('modal');
}

final class _PickText extends GuildTextSelectEvent implements Guarded {
  @override
  String? get customId => 'pick';

  @override
  List<Guard> get guards => [_Refuse()];

  @override
  void handle(GuildSelectContext ctx, List<String> values) =>
      _handled.add('select');
}

final class _GuardedMessage extends GuildMessageCreateEvent implements Guarded {
  @override
  List<Guard> get guards => [_Refuse()];

  @override
  void handle(GuildMessage message) => _handled.add('message');
}

final class _GuardedTask extends TaskHandler implements Guarded {
  @override
  String get name => 'task';

  @override
  List<Guard> get guards => [_Refuse()];

  @override
  void handle(ScheduledTask task) {}
}

void main() {
  late TestBot bot;
  late TestUser user;
  late TestGuild guild;

  setUp(() async {
    _handled.clear();
    bot = await TestBot.create();
    guild = TestGuildBuilder().build();
    user = TestUserBuilder().build();
    bot.dataStore.seed(
      guilds: [guild],
      users: [user],
      members: [TestMemberBuilder().ofGuild(guild).withUser(user).build()],
    );
  });

  tearDown(() => bot.dispose());

  test('a button event refuses the member its guards stop', () async {
    bot.client.register<_BanButton>(
      () => _BanButton([
        RequirePermissions([Permission.banMembers]),
      ]),
    );

    await bot.simulateButton('ban', clickedBy: user, in_: guild);

    expect(_handled, isEmpty);
    expect(bot.actions.interactionReplies, hasLength(1));
    expect(bot.actions.interactionReplies.single.ephemeral, isTrue);
  });

  test('a button event runs once its guards let the member through', () async {
    final event = _BanButton([]);
    bot.client.register<_BanButton>(() => event);

    await bot.simulateButton('ban', clickedBy: user, in_: guild);
    await bot.simulateButton('ban', clickedBy: user, in_: guild);

    expect(_handled, ['button', 'button']);
    expect(event.reads, 1);
  });

  test('a modal event runs its guards', () async {
    bot.client.register<_ReportModal>(_ReportModal.new);

    await bot.simulateModalSubmit(
      'report',
      submittedBy: user,
      in_: guild,
      fields: {'reason': 'spam'},
    );

    expect(_handled, isEmpty);
    expect(bot.actions.interactionReplies, hasLength(1));
  });

  test('a select event runs its guards', () async {
    bot.client.register<_PickText>(_PickText.new);

    await bot.simulateSelect(
      'pick',
      selectedBy: user,
      in_: guild,
      values: ['a'],
    );

    expect(_handled, isEmpty);
    expect(bot.actions.interactionReplies, hasLength(1));
  });

  test('the handler does not run when a guard throws', () async {
    Object? reported;
    bot.client.onEventError = (_, error, _) => reported = error;
    bot.client.register<_BanButton>(() => _BanButton([_Fail()]));

    await bot.simulateButton('ban', clickedBy: user, in_: guild);

    expect(_handled, isEmpty);
    expect(reported, isStateError);
  });

  test('an event without an interaction cannot be guarded', () {
    expect(
      () => bot.client.register<_GuardedMessage>(_GuardedMessage.new),
      throwsArgumentError,
    );
  });

  test('a class whose guards are never read cannot be registered', () {
    expect(
      () => bot.client.register<_GuardedTask>(_GuardedTask.new),
      throwsArgumentError,
    );
  });
}
