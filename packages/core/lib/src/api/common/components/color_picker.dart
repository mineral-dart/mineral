import 'package:mineral/api.dart';

/// A modal component to choose a color.
///
/// It must be placed inside a [Label]. On submit, the handler receives a
/// [Color], or `null` when nothing is chosen.
final class ColorPicker(
  final String customId, {
  final Color? defaultColor,
  final bool? isRequired,
}) implements ModalComponent {
  ComponentType get type => ComponentType.colorPicker;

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
      if (defaultColor != null) 'default': defaultColor!.toInt(),
      if (isRequired != null) 'required': isRequired,
    };
  }
}
