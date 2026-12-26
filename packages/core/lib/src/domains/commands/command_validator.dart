import 'package:mineral/src/api/common/commands/command_helper.dart';
import 'package:mineral/src/api/common/commands/command_kind.dart';
import 'package:mineral/src/api/common/commands/command_type.dart';
import 'package:mineral/src/domains/commands/command_builder.dart';
import 'package:mineral/src/infrastructure/io/exceptions/invalid_command_exception.dart';
import 'package:mineral/src/infrastructure/io/exceptions/missing_property_exception.dart';

const _maxEntries = 25;
const _maxNameLength = 32;
const _maxTextLength = 100;

final _helper = CommandHelper();

/// Checks [command] against the limits Discord applies when it registers it.
///
/// Discord refuses the whole list of commands when one of them is invalid, so
/// the error names the command and the field to fix. Throws an
/// [InvalidCommandException] or a [MissingPropertyException].
void validateCommand(CommandBuilder command) {
  final name = command.name;
  if (name == null) {
    throw MissingPropertyException('Command name is required');
  }

  final json = command.toJson();
  if (json['default_member_permissions'] case final String permissions
      when permissions.startsWith('-')) {
    throw InvalidCommandException(
      'Command "$name": Permission.unknown cannot be a default permission',
    );
  }

  if (commandKind(json) != CommandKind.chatInput) {
    _checkLength('Command "$name"', 'name', name, _maxNameLength);
    return;
  }

  _checkNode('Command "$name"', name, json);
}

/// The kind of a command payload. Discord reads a missing `type` as a slash
/// command.
CommandKind commandKind(Map<String, dynamic> json) =>
    CommandKind.of(json['type'] as int? ?? CommandKind.chatInput.value);

void _checkNode(String label, String path, Map<String, dynamic> json) {
  _checkName(label, 'name', json['name'] as String);
  _checkLength(
    label,
    'description',
    json['description'] as String,
    _maxTextLength,
  );
  _localizations(
    json,
    'name',
  ).forEach((lang, value) => _checkName(label, 'name ($lang)', value));
  _localizations(json, 'description').forEach(
    (lang, value) =>
        _checkLength(label, 'description ($lang)', value, _maxTextLength),
  );
  _checkChoices(label, _maps(json['choices']));
  _checkOptions(label, path, _maps(json['options']));
}

void _checkOptions(
  String label,
  String path,
  List<Map<String, dynamic>> options,
) {
  _checkCount(label, 'options', options.length);

  final names = <String>{};
  var optional = false;
  for (final option in options) {
    final name = option['name'] as String;
    if (!names.add(name)) {
      throw InvalidCommandException('$label declares "$name" twice');
    }

    final nested = _isNested(option);
    if (nested != _isNested(options.first)) {
      throw InvalidCommandException(
        '$label mixes options and sub-commands, Discord accepts only one kind',
      );
    }

    if (!nested) {
      final required = option['required'] == true;
      if (required && optional) {
        throw InvalidCommandException(
          '$label: required option "$name" must come before the optional ones',
        );
      }
      optional = optional || !required;
    }

    _checkNode(
      nested ? 'Command "$path.$name"' : '$label, option "$name"',
      '$path.$name',
      option,
    );
  }
}

void _checkChoices(String label, List<Map<String, dynamic>> choices) {
  _checkCount(label, 'choices', choices.length);

  for (final choice in choices) {
    final name = choice['name'] as String;
    _checkLength(label, 'choice name "$name"', name, _maxTextLength);
    if (choice['value'] case final String value
        when value.runes.length > _maxTextLength) {
      throw InvalidCommandException(
        '$label: the value of choice "$name" is longer than '
        '$_maxTextLength characters',
      );
    }
  }
}

void _checkName(String label, String field, String name) {
  if (!_helper.isValidName(name)) {
    throw InvalidCommandException(
      '$label: $field "$name" must be 1 to $_maxNameLength letters, digits, '
      '"-" or "_", without spaces',
    );
  }
  if (name != name.toLowerCase()) {
    throw InvalidCommandException('$label: $field "$name" must be lowercase');
  }
}

void _checkLength(String label, String field, String value, int max) {
  final length = value.runes.length;
  if (length < 1 || length > max) {
    throw InvalidCommandException(
      '$label: $field must be 1 to $max characters long, got $length',
    );
  }
}

void _checkCount(String label, String field, int count) {
  if (count > _maxEntries) {
    throw InvalidCommandException(
      '$label has $count $field, Discord accepts $_maxEntries',
    );
  }
}

bool _isNested(Map<String, dynamic> option) =>
    option['type'] == CommandType.subCommand.value ||
    option['type'] == CommandType.subCommandGroup.value;

List<Map<String, dynamic>> _maps(Object? value) =>
    List<Map<String, dynamic>>.from(value as Iterable<dynamic>? ?? const []);

Map<String, String> _localizations(Map<String, dynamic> json, String field) =>
    Map<String, String>.from(
      json['${field}_localizations'] as Map<dynamic, dynamic>? ?? const {},
    );
