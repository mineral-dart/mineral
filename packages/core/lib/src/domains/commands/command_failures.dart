import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/commands/command_result.dart';

extension CommandFailures on CommandInteractionManagerContract {
  /// Gives [failure] to [onCommandError]. An error thrown by the hook, most
  /// often a refused answer, is logged and goes no further.
  Future<void> report(CommandFailure failure, LoggerContract logger) async {
    logger
      ..error('${failure.error}')
      ..trace('${failure.stackTrace}');
    try {
      await onCommandError?.call(failure);
    } on Object catch (e, stackTrace) {
      logger
        ..error('onCommandError failed for "${failure.commandName}": $e')
        ..trace('$stackTrace');
    }
  }
}
