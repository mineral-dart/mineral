import 'dart:io';

import 'package:mineral/src/api/common/commands/builder/command_definition_builder.dart';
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
