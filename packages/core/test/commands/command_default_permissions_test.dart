import 'dart:io';

import 'package:mineral/src/api/common/commands/builder/command_declaration_builder.dart';
import 'package:mineral/src/api/common/commands/builder/command_definition_builder.dart';
import 'package:mineral/src/api/common/commands/builder/message_command_builder.dart';
import 'package:mineral/src/api/common/commands/builder/user_command_builder.dart';
import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/domains/commands/command_builder.dart';
import 'package:mineral/src/domains/commands/command_validator.dart';
import 'package:mineral/src/infrastructure/io/exceptions/invalid_command_exception.dart';
import 'package:test/test.dart';

const _key = 'default_member_permissions';

CommandBuilder _slash([List<Permission>? permissions]) {
  final builder = CommandDeclarationBuilder()
    ..setName('ban')
    ..setDescription('Ban a member')
    ..setHandle((ctx, options) {});
  return permissions == null
      ? builder
      : builder.setDefaultPermissions(permissions);
}

CommandBuilder _user([List<Permission>? permissions]) {
  final builder = UserCommandBuilder()
    ..setName('Ban')
    ..setHandle((ctx, options) {});
  return permissions == null
      ? builder
      : builder.setDefaultPermissions(permissions);
}

CommandBuilder _message([List<Permission>? permissions]) {
  final builder = MessageCommandBuilder()
    ..setName('Report')
    ..setHandle((ctx, options) {});
  return permissions == null
      ? builder
      : builder.setDefaultPermissions(permissions);
}

void main() {
  final builders = {'slash': _slash, 'user': _user, 'message': _message};

  for (final MapEntry(key: kind, value: build) in builders.entries) {
    group('default permissions of a $kind command', () {
      test('are not sent when they are not set', () {
        expect(build().toJson().containsKey(_key), isFalse);
      });

      test('are sent as one bitfield, in a string', () {
        final json = build([
          Permission.banMembers,
          Permission.moderateMembers,
        ]).toJson();

        expect(json[_key], '${(1 << 2) | (1 << 40)}');
      });

      test('are "0" for an empty list', () {
        expect(build([]).toJson()[_key], '0');
      });

      test('refuse the unknown permission', () {
        expect(
          () => validateCommand(build([Permission.unknown])),
          throwsA(isA<InvalidCommandException>()),
        );
        expect(
          () => validateCommand(build([Permission.banMembers])),
          returnsNormally,
        );
      });
    });
  }

  test('are set on a command loaded from a file', () {
    final directory = Directory.systemTemp.createTempSync('mineral_command');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ban.yaml')
      ..writeAsStringSync('''
commands:
  ban:
    name:
      _default: ban
    description:
      _default: Ban a member
''');

    final builder = CommandDefinitionBuilder()
      ..using(file)
      ..configure<CommandDeclarationBuilder>(
        'ban',
        (command) => command.setDefaultPermissions([Permission.banMembers]),
      );

    expect(builder.toJson()[_key], '4');
  });
}
