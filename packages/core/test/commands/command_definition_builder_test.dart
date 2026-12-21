import 'dart:io';

import 'package:mineral/src/api/common/commands/builder/command_definition_builder.dart';
import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/infrastructure/io/exceptions/invalid_command_exception.dart';
import 'package:test/test.dart';

const _yaml = '''
commands:
  ping:
    name:
      _default: ping
      fr: pong
    description:
      _default: Replies
      fr: Repond
''';

void main() {
  group('CommandDefinitionBuilder', () {
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('definition_builder_test');
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    File write(String name, String content) =>
        File('${dir.path}/$name')..writeAsStringSync(content);

    group('groups', () {
      test('serializes group description translations', () {
        final file = write('group.json', '''
{
  "groups": {
    "admin": {
      "name": {"_default": "admin", "fr": "administrateur"},
      "description": {"_default": "Admin tools", "fr": "Outils admin"}
    }
  }
}
''');

        final builder = CommandDefinitionBuilder()..using(file);
        final group = builder.command.groups.single.toJson();

        expect(group['name_localizations'], {'fr': 'administrateur'});
        expect(group['description_localizations'], {'fr': 'Outils admin'});
      });

      test('resolves a mixed-case group name for its sub-commands', () {
        final file = write('mixed_group.json', '''
{
  "groups": {
    "admin": {
      "name": {"_default": "Admin"},
      "description": {"_default": "Admin tools"}
    }
  },
  "commands": {
    "admin.ban": {
      "group": "Admin",
      "name": {"_default": "ban"},
      "description": {"_default": "Bans"}
    }
  }
}
''');

        final builder = CommandDefinitionBuilder()..using(file);

        expect(builder.command.groups.single.name, 'admin');
        expect(builder.command.groups.single.commands.single.name, 'ban');
      });
    });

    group('options', () {
      test('serializes option translations', () {
        final file = write('option.json', '''
{
  "commands": {
    "ping": {
      "name": {"_default": "ping"},
      "description": {"_default": "Replies"},
      "options": [
        {
          "type": "string",
          "name": {"_default": "target", "fr": "cible"},
          "description": {"_default": "The target", "fr": "La cible"}
        },
        {
          "type": "choice.string",
          "name": {"_default": "mode", "fr": "mode-fr"},
          "description": {"_default": "The mode"},
          "choices": [{"name": "a", "value": "a"}]
        }
      ]
    }
  }
}
''');

        final options =
            (CommandDefinitionBuilder()..using(file)).toJson()['options']
                as List;
        final first = options[0] as Map<String, dynamic>;
        final second = options[1] as Map<String, dynamic>;

        expect(first['name_localizations'], {'fr': 'cible'});
        expect(first['description_localizations'], {'fr': 'La cible'});
        expect(second['name_localizations'], {'fr': 'mode-fr'});
        expect(second.containsKey('description_localizations'), isFalse);
      });

      test('declares a boolean option', () {
        final file = write('boolean.json', '''
{
  "commands": {
    "ping": {
      "name": {"_default": "ping"},
      "description": {"_default": "Replies"},
      "options": [
        {
          "type": "boolean",
          "name": {"_default": "loud"},
          "description": {"_default": "Be loud"}
        }
      ]
    }
  }
}
''');

        final options =
            (CommandDefinitionBuilder()..using(file)).toJson()['options']
                as List;

        expect((options.single as Map<String, dynamic>)['type'], 5);
      });

      test('Option serializes localizations only when provided', () {
        expect(
          Option.string(name: 'a', description: 'b').toJson(),
          isNot(contains('name_localizations')),
        );
        expect(
          Option.boolean(
            name: 'a',
            description: 'b',
            nameLocalizations: {Lang.fr: 'x'},
          ).toJson()['name_localizations'],
          {'fr': 'x'},
        );
      });
    });

    group('using', () {
      test('loads a .yaml definition', () {
        final builder = CommandDefinitionBuilder()
          ..using(write('cmd.yaml', _yaml));

        final json = builder.toJson();
        expect(json['name'], 'ping');
        expect(json['description'], 'Replies');
        expect(json['name_localizations'], {'fr': 'pong'});
      });

      test('loads a .yml definition', () {
        final builder = CommandDefinitionBuilder()
          ..using(write('cmd.yml', _yaml));

        expect(builder.toJson()['name'], 'ping');
      });

      test('rejects several root commands in one definition', () {
        final file = write('multi.json', '''
{
  "commands": {
    "ping": {
      "name": {"_default": "ping"},
      "description": {"_default": "Replies"}
    },
    "pong": {
      "name": {"_default": "pong"},
      "description": {"_default": "Replies"}
    }
  }
}
''');

        expect(
          () => CommandDefinitionBuilder().using(file),
          throwsA(isA<InvalidCommandException>()),
        );
      });
    });
  });
}
