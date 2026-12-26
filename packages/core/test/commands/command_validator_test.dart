import 'package:mineral/api.dart';
import 'package:mineral/src/domains/commands/command_interaction_manager.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_entity_context.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';

CommandDeclarationBuilder _command([String name = 'ban']) =>
    CommandDeclarationBuilder()
      ..setName(name)
      ..setDescription('Ban a member')
      ..setHandle<CommandContext>((ctx, options) {});

Option _option(String name, {bool required = false, String? description}) =>
    Option.string(
      name: name,
      description: description ?? 'An option',
      required: required,
    );

void _subCommand(SubCommandBuilder builder, [String name = 'add']) => builder
  ..setName(name)
  ..setDescription('Add a member')
  ..setHandle<CommandContext>((ctx, options) {});

void main() {
  late CommandInteractionManager manager;

  setUp(() {
    manager = CommandInteractionManager(
      dataStore: FakeDataStore(FakeHttpClient()),
      marshaller: FakeMarshaller(),
      ctx: fakeEntityContext(),
    );
  });

  void refuses<T extends Exception>(CommandBuilder command, String message) {
    expect(
      () => manager.addCommand(command),
      throwsA(isA<T>().having((e) => '$e', 'message', contains(message))),
    );
    expect(manager.commands, isEmpty);
    expect(manager.commandsHandler, isEmpty);
  }

  test('accepts a command at the limits', () {
    final command = _command('b' * 32)..setDescription('d' * 100);
    for (var i = 0; i < 25; i++) {
      command.addOption(_option('option-$i', required: i < 3));
    }

    manager.addCommand(command);

    expect(manager.commands, [command]);
  });

  test('accepts sub-commands and groups side by side', () {
    manager.addCommand(
      CommandDeclarationBuilder()
        ..setName('member')
        ..setDescription('Members')
        ..addSubCommand(_subCommand)
        ..createGroup(
          (group) => group
            ..setName('role')
            ..setDescription('Roles')
            ..addSubCommand(_subCommand),
        ),
    );

    expect(manager.commandsHandler.map((e) => e.name), [
      'member.add',
      'member.role.add',
    ]);
  });

  group('refuses', () {
    test('a command without description', () {
      refuses<MissingPropertyException>(
        CommandDeclarationBuilder()..setName('ban'),
        'Command "ban" has no description',
      );
    });

    test('a command without handler', () {
      refuses<MissingMethodException>(
        CommandDeclarationBuilder()
          ..setName('ban')
          ..setDescription('Ban a member'),
        'Command "ban" has no handler',
      );
    });

    test('a grouped sub-command without handler', () {
      refuses<MissingMethodException>(
        CommandDeclarationBuilder()
          ..setName('member')
          ..setDescription('Members')
          ..createGroup(
            (group) => group
              ..setName('role')
              ..setDescription('Roles')
              ..addSubCommand(
                (command) => command
                  ..setName('add')
                  ..setDescription('Add a role'),
              ),
          ),
        'Command "member.role.add" has no handler',
      );
    });

    test('an empty or too long description', () {
      refuses<InvalidCommandException>(
        _command()..setDescription(''),
        'Command "ban": description must be 1 to 100 characters long, got 0',
      );
      refuses<InvalidCommandException>(
        _command()..setDescription('d' * 101),
        'got 101',
      );
    });

    test('a translated description that is too long', () {
      refuses<InvalidCommandException>(
        _command()..setDescription(
          'Ban a member',
          translation: Translation({
            'description': {Lang.fr: 'd' * 101},
          }),
        ),
        'description (fr)',
      );
    });

    test('an option name with a space or an uppercase letter', () {
      refuses<InvalidCommandException>(
        _command()..addOption(_option('the reason')),
        'Command "ban", option "the reason": name "the reason" must be',
      );
      refuses<InvalidCommandException>(
        _command()..addOption(_option('Reason')),
        'name "Reason" must be lowercase',
      );
    });

    test('an option description that is too long', () {
      refuses<InvalidCommandException>(
        _command()..addOption(_option('reason', description: 'd' * 101)),
        'Command "ban", option "reason": description',
      );
    });

    test('two options with one name', () {
      refuses<InvalidCommandException>(
        _command()
          ..addOption(_option('reason'))
          ..addOption(_option('reason')),
        'Command "ban" declares "reason" twice',
      );
    });

    test('a required option after an optional one', () {
      refuses<InvalidCommandException>(
        _command()
          ..addOption(_option('reason'))
          ..addOption(_option('member', required: true)),
        'required option "member" must come before the optional ones',
      );
    });

    test('more than 25 options', () {
      final command = _command();
      for (var i = 0; i < 26; i++) {
        command.addOption(_option('option-$i'));
      }

      refuses<InvalidCommandException>(command, 'has 26 options');
    });

    test('more than 25 choices and too long choices', () {
      refuses<InvalidCommandException>(
        _command()..addOption(
          ChoiceOption.integer(
            name: 'days',
            description: 'Days',
            choices: [for (var i = 0; i < 26; i++) Choice('$i', i)],
          ),
        ),
        'option "days" has 26 choices',
      );
      refuses<InvalidCommandException>(
        _command()..addOption(
          ChoiceOption.string(
            name: 'reason',
            description: 'Reason',
            choices: [Choice('spam', 's' * 101)],
          ),
        ),
        'the value of choice "spam" is longer than 100 characters',
      );
    });

    test('options next to sub-commands', () {
      refuses<InvalidCommandException>(
        _command()
          ..addOption(_option('reason'))
          ..addSubCommand(_subCommand),
        'mixes options and sub-commands',
      );
    });

    test('an invalid option of a sub-command, with its path', () {
      refuses<InvalidCommandException>(
        _command('member')..addSubCommand(
          (command) => _subCommand(command..addOption(_option('the reason'))),
        ),
        'Command "member.add", option "the reason"',
      );
    });
  });

  group('duplicates', () {
    test('refuses the same name, kind and scope', () {
      manager.addCommand(_command());

      expect(
        () => manager.addCommand(_command()),
        throwsA(isA<InvalidCommandException>()),
      );
      expect(manager.commands, hasLength(1));
    });

    test('accepts the same name in another scope or kind', () {
      manager
        ..addCommand(_command())
        ..addCommand(_command()..setContext(CommandContextType.global))
        ..addCommand(
          UserCommandBuilder()
            ..setName('ban')
            ..setHandle((ctx, options) {}),
        );

      expect(manager.commands, hasLength(3));
    });
  });
}
