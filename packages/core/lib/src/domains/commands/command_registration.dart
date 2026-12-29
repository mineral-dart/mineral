import 'package:collection/collection.dart';
import 'package:mineral/src/api/common/commands/command_context_type.dart';
import 'package:mineral/src/api/common/commands/command_kind.dart';
import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/domains/guards/guard.dart';

final class CommandRegistration {
  final String name;
  final Function handler;
  final List<CommandOption> declaredOptions;
  final List<Guard> guards;
  final CommandKind kind;

  /// Where the command is registered, `null` when it is not known.
  final CommandContextType? context;

  const CommandRegistration({
    required this.name,
    required this.handler,
    required this.declaredOptions,
    this.guards = const [],
    this.kind = CommandKind.chatInput,
    this.context,
  });

  CommandRegistration of(CommandKind kind, CommandContextType context) =>
      CommandRegistration(
        name: name,
        handler: handler,
        declaredOptions: declaredOptions,
        guards: guards,
        kind: kind,
        context: context,
      );
}

extension CommandRegistrations on Iterable<CommandRegistration> {
  /// The registration for the [data] of an interaction.
  ///
  /// Discord accepts one command per name, kind and scope. `guild_id` is only in
  /// the data of a command registered on a guild.
  CommandRegistration? match(Map<String, dynamic> data, CommandKind kind) {
    final context = data['guild_id'] == null
        ? CommandContextType.global
        : CommandContextType.guild;
    final candidates = where(
      (registration) =>
          registration.name == data['name'] && registration.kind == kind,
    );

    return candidates.firstWhereOrNull(
          (registration) => registration.context == context,
        ) ??
        candidates.firstOrNull;
  }
}
