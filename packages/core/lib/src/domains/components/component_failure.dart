import 'package:mineral/src/domains/components/interactives/components/interactive_component.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

/// What the component that threw was doing, given to `onComponentFailure`.
final class const ComponentFailure({
  required final InteractiveComponent component,
  required final Object error,
  required final StackTrace stackTrace,

  /// Answers the member who used the component.
  ///
  /// When the handler answered before it failed, `reply` is refused and
  /// `followup` works.
  /// ```dart
  /// client.onComponentFailure = (failure) async {
  ///   await failure.interaction.followup(
  ///     builder: MessageBuilder.text('Something went wrong.'),
  ///     ephemeral: true,
  ///   );
  /// };
  /// ```
  required final InteractionContract interaction,
}) {
  @override
  String toString() =>
      'ComponentFailure(component: "${component.customId}", error: $error)';
}
