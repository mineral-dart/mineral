import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/domains/guards/guard.dart';

final class CommandRegistration {
  final String name;
  final Function handler;
  final List<CommandOption> declaredOptions;
  final List<Guard> guards;

  const CommandRegistration({
    required this.name,
    required this.handler,
    required this.declaredOptions,
    this.guards = const [],
  });
}
