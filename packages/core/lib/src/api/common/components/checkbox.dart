import 'package:mineral/api.dart';

/// A single yes/no modal component.
///
/// It must be placed inside a [Label]. On submit, the handler receives its
/// state as a `bool`.
final class Checkbox(final String customId, {final bool? isDefault})
    implements ModalComponent {
  ComponentType get type => ComponentType.checkbox;

  /// Creates a checkbox.
  ///
  /// Throws an [ArgumentError] when [customId] is not 1-100 characters.
  this {
    if (customId.isEmpty || customId.length > 100) {
      throw ArgumentError.value(
        customId,
        'customId',
        'must be 1-100 characters',
      );
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'custom_id': customId,
      if (isDefault != null) 'default': isDefault,
    };
  }
}
