import 'package:mineral/src/api/common/commands/builder/sub_command_builder.dart';
import 'package:mineral/src/api/common/commands/builder/translation.dart';
import 'package:mineral/src/api/common/commands/command_helper.dart';
import 'package:mineral/src/api/common/commands/command_type.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/infrastructure/io/exceptions/missing_property_exception.dart';

final class CommandGroupBuilder {
  final CommandHelper _helper = CommandHelper();

  String? name;
  Map<String, String>? _nameLocalizations;
  String? _description;
  Map<String, String>? _descriptionLocalizations;
  final List<SubCommandBuilder> commands = [];
  final List<Guard> guards = [];

  CommandGroupBuilder();

  CommandGroupBuilder setName(String name, {Translation? translation}) {
    _helper.verifyName(name);

    this.name = name.toLowerCase();

    if (translation != null) {
      final localizations = _helper.extractTranslations('name', translation);

      for (final nameTranslation in localizations?.values ?? <String>[]) {
        _helper.verifyName(nameTranslation);
      }

      _nameLocalizations = localizations?.map(
        (key, value) => MapEntry(key, value.toLowerCase()),
      );
    }

    return this;
  }

  CommandGroupBuilder setDescription(
    String description, {
    Translation? translation,
  }) {
    _description = description;
    if (translation != null) {
      _descriptionLocalizations = _helper.extractTranslations(
        'description',
        translation,
      );
    }
    return this;
  }

  /// Adds a condition to run the sub-commands of the group. The guards run in the order they were
  /// added and stop at the first refusal.
  /// ```dart
  /// command
  ///   ..addGuard(RequirePermissions([Permission.banMembers]))
  ///   ..addGuard(Cooldown(Duration(seconds: 30)));
  /// ```
  CommandGroupBuilder addGuard(Guard guard) {
    guards.add(guard);
    return this;
  }

  CommandGroupBuilder addSubCommand(void Function(SubCommandBuilder) command) {
    final builder = SubCommandBuilder();
    command(builder);
    commands.add(builder);
    return this;
  }

  Map<String, dynamic> toJson() {
    if (name == null) {
      throw MissingPropertyException('Command group name is required');
    }

    if (_description == null) {
      throw MissingPropertyException(
        'Command group "$name" has no description',
      );
    }

    return {
      'name': name,
      'name_localizations': _nameLocalizations,
      'description': _description,
      'description_localizations': _descriptionLocalizations,
      'type': CommandType.subCommandGroup.value,
      'options': commands.map((e) => e.toJson()).toList(),
    };
  }

  factory CommandGroupBuilder.fromJson(Map<String, dynamic> json) {
    final builder = CommandGroupBuilder()
      ..setName(json['name'] as String)
      ..setDescription(json['description'] as String);

    for (final command in json['commands'] as Iterable<dynamic>) {
      final commandMap = command as Map<String, dynamic>;
      builder.addSubCommand((builder) {
        builder
          ..setName(commandMap['name'] as String)
          ..setDescription(commandMap['description'] as String);
      });
    }

    return builder;
  }
}
