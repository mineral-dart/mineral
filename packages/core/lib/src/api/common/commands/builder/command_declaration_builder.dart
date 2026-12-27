import 'package:mineral/src/api/common/commands/application_integration_type.dart';
import 'package:mineral/src/api/common/commands/builder/command_group_builder.dart';
import 'package:mineral/src/api/common/commands/builder/sub_command_builder.dart';
import 'package:mineral/src/api/common/commands/builder/translation.dart';
import 'package:mineral/src/api/common/commands/command_context_type.dart';
import 'package:mineral/src/api/common/commands/command_helper.dart';
import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/api/common/commands/command_type.dart';
import 'package:mineral/src/api/common/commands/interaction_context_type.dart';
import 'package:mineral/src/api/common/commands/sub_command_declaration.dart';
import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/domains/commands/command_builder.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/commands/command_handler.dart';
import 'package:mineral/src/domains/commands/command_registration.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/infrastructure/io/exceptions/invalid_command_exception.dart';
import 'package:mineral/src/infrastructure/io/exceptions/missing_method_exception.dart';
import 'package:mineral/src/infrastructure/io/exceptions/missing_property_exception.dart';

final class CommandDeclarationBuilder implements CommandBuilder {
  final CommandHelper _helper = CommandHelper();

  @override
  String? name;
  Map<String, String>? _nameLocalizations;
  String? _description;
  Map<String, String>? _descriptionLocalizations;
  @override
  CommandContextType context = CommandContextType.guild;
  List<ApplicationIntegrationType>? integrationTypes;
  List<InteractionContextType>? interactionContexts;
  List<Permission>? defaultPermissions;
  final List<CommandOption> options = [];
  final List<SubCommandBuilder> subCommands = [];
  final List<CommandGroupBuilder> groups = [];
  final List<Guard> guards = [];
  Function? _handle;

  CommandDeclarationBuilder setName(String name, {Translation? translation}) {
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

  CommandDeclarationBuilder setContext(CommandContextType context) {
    this.context = context;
    return this;
  }

  CommandDeclarationBuilder setIntegrationTypes(
    List<ApplicationIntegrationType> types,
  ) {
    integrationTypes = types;
    return this;
  }

  CommandDeclarationBuilder setInteractionContexts(
    List<InteractionContextType> contexts,
  ) {
    interactionContexts = contexts;
    return this;
  }

  /// Sets the permissions a member needs to see and run the command. The
  /// member must have all of [permissions].
  ///
  /// An empty list keeps the command for administrators. Without a call,
  /// everyone can run it. The administrators of a guild can change this in the
  /// settings of the guild, and Discord ignores it in direct messages.
  CommandDeclarationBuilder setDefaultPermissions(
    List<Permission> permissions,
  ) {
    defaultPermissions = permissions;
    return this;
  }

  CommandDeclarationBuilder setDescription(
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

  CommandDeclarationBuilder addOption<T extends CommandOption>(T option) {
    options.add(option);
    return this;
  }

  /// Adds a condition to run the command. The guards run in the order they were
  /// added and stop at the first refusal.
  ///
  /// They also apply to the sub-commands, before their own guards.
  /// ```dart
  /// command
  ///   ..addGuard(RequirePermissions([Permission.banMembers]))
  ///   ..addGuard(Cooldown(Duration(seconds: 30)));
  /// ```
  CommandDeclarationBuilder addGuard(Guard guard) {
    guards.add(guard);
    return this;
  }

  CommandDeclarationBuilder setHandle<T extends CommandContext>(
    CommandHandler<T> fn,
  ) {
    _handle = fn;
    return this;
  }

  CommandDeclarationBuilder addSubCommand(Function(SubCommandBuilder) command) {
    final builder = SubCommandBuilder();
    command(builder);

    subCommands.add(builder);
    return this;
  }

  CommandDeclarationBuilder registerSubCommand(Function subCommandFactory) {
    final instance = subCommandFactory();

    if (instance is! SubCommandDeclaration) {
      throw InvalidCommandException(
        'Factory must return a SubCommandDeclaration instance',
      );
    }

    final builder = instance.build();
    subCommands.add(builder);
    return this;
  }

  CommandDeclarationBuilder createGroup(Function(CommandGroupBuilder) group) {
    final builder = CommandGroupBuilder();
    group(builder);

    groups.add(builder);
    return this;
  }

  @override
  Map<String, dynamic> toJson() {
    if (name == null) {
      throw MissingPropertyException('Command name is required');
    }

    if (_description == null) {
      throw MissingPropertyException('Command "$name" has no description');
    }

    final List<Map<String, dynamic>> options = [
      for (final option in this.options) option.toJson(),
      for (final subCommand in subCommands) subCommand.toJson(),
      for (final group in groups) group.toJson(),
    ];

    return {
      'name': name,
      'name_localizations': _nameLocalizations,
      'description': _description,
      'description_localizations': _descriptionLocalizations,
      if (subCommands.isEmpty && groups.isEmpty)
        'type': CommandType.subCommand.value,
      'options': options,
      if (integrationTypes != null)
        'integration_types': integrationTypes!.map((e) => e.value).toList(),
      if (interactionContexts != null)
        'contexts': interactionContexts!.map((e) => e.value).toList(),
      if (defaultPermissions != null)
        'default_member_permissions': listToBitfield(
          defaultPermissions!,
        ).toString(),
    };
  }

  @override
  List<CommandRegistration> reduceHandlers() {
    if (subCommands.isEmpty && groups.isEmpty) {
      final handler = _handle;
      if (handler == null) {
        throw MissingMethodException('Command "$name" has no handler');
      }

      return [
        CommandRegistration(
          name: '$name',
          handler: handler,
          declaredOptions: List.unmodifiable(options),
          guards: List.unmodifiable(guards),
        ),
      ];
    }

    final List<CommandRegistration> registrations = [];

    for (final subCommand in subCommands) {
      if (subCommand.handle case null) {
        throw MissingMethodException(
          'Command "$name.${subCommand.name}" has no handler',
        );
      }

      registrations.add(
        CommandRegistration(
          name: '$name.${subCommand.name}',
          handler: subCommand.handle!,
          declaredOptions: List.unmodifiable(subCommand.options),
          guards: List.unmodifiable([...guards, ...subCommand.guards]),
        ),
      );
    }

    for (final group in groups) {
      for (final subCommand in group.commands) {
        final handler = subCommand.handle;
        if (handler == null) {
          throw MissingMethodException(
            'Command "$name.${group.name}.${subCommand.name}" has no handler',
          );
        }

        registrations.add(
          CommandRegistration(
            name: '$name.${group.name}.${subCommand.name}',
            handler: handler,
            declaredOptions: List.unmodifiable(subCommand.options),
            guards: List.unmodifiable([
              ...guards,
              ...group.guards,
              ...subCommand.guards,
            ]),
          ),
        );
      }
    }

    return registrations;
  }

  @override
  CommandDeclarationBuilder? get declaration => this;
}
