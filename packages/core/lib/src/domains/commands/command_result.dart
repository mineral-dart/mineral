import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

sealed class const CommandResult();

final class const CommandSuccess() extends CommandResult;

final class const CommandFailure({
  required final String commandName,
  required final Object error,
  required final StackTrace stackTrace,

  /// The option whose `onAutocomplete` failed, or `null` when the command
  /// itself failed.
  final String? optionName,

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
  final InteractionContract? interaction,
}) extends CommandResult {
  @override
  String toString() => 'CommandFailure(command: "$commandName", error: $error)';
}
