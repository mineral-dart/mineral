import 'dart:async';

import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';

/// Decides whether a command or a component runs for an interaction.
///
/// ```dart
/// final class RequireStaff implements Guard {
///   @override
///   MessageBuilder? check(GuardedInteraction interaction) =>
///       interaction.roleIds.contains(staffRoleId)
///       ? null
///       : MessageBuilder.text('This command is for the staff.');
/// }
/// ```
abstract interface class Guard {
  /// Returns `null` to let the interaction through, or the message that refuses
  /// it. Only the user sees that message.
  ///
  /// Discord waits 3 seconds for an answer, the time of every guard included.
  FutureOr<MessageBuilder?> check(GuardedInteraction interaction);
}

/// An interactive component, or the event of a button, a modal or a select menu,
/// that only runs when its [guards] let the user through.
///
/// `client.register` throws an [ArgumentError] for any other guarded class. The
/// guards of a command are set on its builder.
///
/// ```dart
/// final class CloseTicket implements InteractiveButton, Guarded {
///   @override
///   List<Guard> get guards => [
///     RequirePermissions([Permission.manageChannels]),
///   ];
///   // ...
/// }
/// ```
abstract interface class Guarded {
  /// Read once, when the class is registered. The guards run in this order
  /// and stop at the first refusal.
  List<Guard> get guards;
}
