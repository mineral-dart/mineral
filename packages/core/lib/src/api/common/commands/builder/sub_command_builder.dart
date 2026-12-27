import 'package:mineral/src/api/common/commands/builder/translation.dart';
import 'package:mineral/src/api/common/commands/command_helper.dart';
import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/api/common/commands/command_type.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/commands/command_handler.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/infrastructure/io/exceptions/missing_property_exception.dart';

final class SubCommandBuilder {
  final CommandHelper _helper = CommandHelper();

  String? name;
  Map<String, String>? _nameLocalizations;
  String? _description;
  Map<String, String>? _descriptionLocalizations;
  final List<CommandOption> options = [];
  final List<Guard> guards = [];
  Function? handle;

  SubCommandBuilder();

  SubCommandBuilder setName(String name, {Translation? translation}) {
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

  SubCommandBuilder setDescription(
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

  SubCommandBuilder addOption<T extends CommandOption>(T option) {
    options.add(option);
    return this;
  }

  /// Adds a condition to run the sub-command. The guards run in the order they were
  /// added and stop at the first refusal.
  /// ```dart
  /// command
  ///   ..addGuard(RequirePermissions([Permission.banMembers]))
  ///   ..addGuard(Cooldown(Duration(seconds: 30)));
  /// ```
  SubCommandBuilder addGuard(Guard guard) {
    guards.add(guard);
    return this;
  }

  SubCommandBuilder setHandle<T extends CommandContext>(CommandHandler<T> fn) {
    handle = fn;
    return this;
  }

  Map<String, dynamic> toJson() {
    if (name == null) {
      throw MissingPropertyException('Sub-command name is required');
    }

    if (_description == null) {
      throw MissingPropertyException('Sub-command "$name" has no description');
    }

    return {
      'name': name,
      'name_localizations': _nameLocalizations,
      'description': _description,
      'description_localizations': _descriptionLocalizations,
      'type': CommandType.subCommand.value,
      'options': options.map((e) => e.toJson()).toList(),
    };
  }
}
