import 'package:mineral/src/domains/components/interactives/components/interactive_component.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

/// What the component that threw was doing, given to `onComponentFailure`.
final class ComponentFailure {
  final InteractiveComponent component;
  final Object error;
  final StackTrace stackTrace;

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
  final InteractionContract interaction;

  const ComponentFailure({
    required this.component,
    required this.error,
    required this.stackTrace,
    required this.interaction,
  });

  @override
  String toString() =>
      'ComponentFailure(component: "${component.customId}", error: $error)';
}
