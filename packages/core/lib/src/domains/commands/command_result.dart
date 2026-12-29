import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

sealed class CommandResult {
  const CommandResult();
}

final class CommandSuccess extends CommandResult {
  const CommandSuccess();
}

final class CommandFailure extends CommandResult {
  final String commandName;
  final Object error;
  final StackTrace stackTrace;

  /// The option whose `onAutocomplete` failed, or `null` when the command
  /// itself failed.
  final String? optionName;

  /// Answers the member who used the command, or `null` when an autocomplete
  /// failed: Discord accepts no message there.
  ///
  /// When the command answered before it failed, `reply` is refused and
  /// `followup` works.
  /// ```dart
  /// client.onCommandError = (failure) async {
  ///   await failure.interaction?.reply(
  ///     builder: MessageBuilder.text('Something went wrong.'),
  ///     ephemeral: true,
  ///   );
  /// };
  /// ```
  final InteractionContract? interaction;

  const CommandFailure({
    required this.commandName,
    required this.error,
    required this.stackTrace,
    this.optionName,
    this.interaction,
  });

  @override
  String toString() => 'CommandFailure(command: "$commandName", error: $error)';
}
