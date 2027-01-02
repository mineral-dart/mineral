import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

const _fruits = ['apple', 'apricot', 'banana'];

final class _Fruit implements CommandDeclaration {
  bool isClosed = false;
  AutocompleteContext? seen;
  Guild? guild;

  Future<List<Choice<String>>> complete(AutocompleteContext ctx) async {
    seen = ctx;
    guild = await ctx.resolveGuild();
    return [
      for (final fruit in _fruits)
        if (fruit.startsWith(ctx.value)) Choice(fruit.toUpperCase(), fruit),
    ];
  }

  List<Choice<int>> fail(AutocompleteContext ctx) => throw StateError('broken');

  void handle(CommandContext ctx, CommandOptions options) {}

  List<CommandOption> get _options => [
    Option.string(
      name: 'fruit',
      description: 'Fruit',
      autocomplete: true,
      onAutocomplete: complete,
    ),
    Option.integer(
      name: 'weight',
      description: 'Weight',
      autocomplete: true,
      onAutocomplete: fail,
    ),
    Option.user(name: 'owner', description: 'Owner'),
  ];

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('fruit')
    ..setDescription('Fruit')
    ..setContext(.global)
    ..addGuard(_Closed(this))
    ..addSubCommand((command) {
      command
        ..setName('eat')
        ..setDescription('Eat')
        ..setHandle(handle);
      _options.forEach(command.addOption);
    });
}

final class _GuildOnly implements CommandDeclaration {
  void handle(GuildCommandContext ctx, CommandOptions options) {}

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('guild-only')
    ..setDescription('Guild only')
    ..setContext(.guild)
    ..addOption(
      Option.string(
        name: 'fruit',
        description: 'Fruit',
        autocomplete: true,
        onAutocomplete: (_) => [Choice('Apple', 'apple')],
      ),
    )
    ..setHandle(handle);
}

final class _Closed(final _Fruit _command) implements Guard {
  @override
  MessageBuilder? check(GuardedInteraction interaction) =>
      _command.isClosed ? MessageBuilder.text('no') : null;
}

void main() {
  late TestBot bot;
  late _Fruit command;
  final user = TestUserBuilder().withUsername('alice').build();
  final guild = TestGuildBuilder().withName('Mineral HQ').build();

  setUp(() async {
    bot = await TestBot.create();
    command = _Fruit();
    bot.client.register<_Fruit>(() => command);
  });
  tearDown(() => bot.dispose());

  test('returns the choices that Discord receives', () async {
    final choices = await bot.simulateAutocomplete(
      'fruit.eat',
      option: 'fruit',
      typed: 'ap',
      invokedBy: user,
    );

    expect([for (final choice in choices) choice.name], ['APPLE', 'APRICOT']);
    expect([for (final choice in choices) choice.value], ['apple', 'apricot']);
    expect(command.seen?.user?.username, 'alice');
    expect(command.guild, isNull);
  });

  test('a refused member gets no choice', () async {
    command.isClosed = true;

    final choices = await bot.simulateAutocomplete(
      'fruit.eat',
      option: 'fruit',
      invokedBy: user,
    );

    expect(choices, isEmpty);
    expect(command.seen, isNull);
  });

  test('gives the other options and the guild to the handler', () async {
    await bot.simulateAutocomplete(
      'fruit.eat',
      option: 'fruit',
      typed: 'b',
      options: {'weight': 3, 'owner': user},
      invokedBy: user,
      in_: guild,
    );

    expect(command.seen?.options, {'weight': 3, 'owner': user.id});
    expect(command.seen?.member?.username, 'alice');
    expect(command.guild?.name, 'Mineral HQ');
  });

  test('is recorded as an autocomplete, not as a reply', () async {
    await bot.simulateAutocomplete(
      'fruit.eat',
      option: 'fruit',
      invokedBy: user,
    );

    expect(bot.actions.interactionReplies, isEmpty);
    expect(
      bot.actions.all.single,
      isA<AutocompleteAnswer>().having(
        (a) => a.choices,
        'choices',
        hasLength(3),
      ),
    );
  });

  test('a handler that throws goes to the errors', () async {
    final choices = await bot.simulateAutocomplete(
      'fruit.eat',
      option: 'weight',
      typed: '1',
      invokedBy: user,
    );

    expect(choices, isEmpty);
    expect(bot.errors.single.error, isA<StateError>());
  });

  test('an unknown command or option throws', () async {
    for (final (name, option) in [
      ('nope', 'fruit'),
      ('fruit.eat', 'nope'),
      ('fruit.eat', 'owner'),
    ]) {
      await expectLater(
        bot.simulateAutocomplete(name, option: option, invokedBy: user),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains(name), contains(option)),
          ),
        ),
      );
    }
  });

  test('a guild command needs a guild', () async {
    bot.client.register<_GuildOnly>(_GuildOnly.new);

    await expectLater(
      bot.simulateAutocomplete('guild-only', option: 'fruit', invokedBy: user),
      throwsStateError,
    );
    expect(
      await bot.simulateAutocomplete(
        'guild-only',
        option: 'fruit',
        invokedBy: user,
        in_: guild,
      ),
      hasLength(1),
    );
  });

  test('the focused option cannot be in the options', () async {
    await expectLater(
      bot.simulateAutocomplete(
        'fruit.eat',
        option: 'fruit',
        options: {'fruit': 'apple'},
        invokedBy: user,
      ),
      throwsArgumentError,
    );
  });
}
