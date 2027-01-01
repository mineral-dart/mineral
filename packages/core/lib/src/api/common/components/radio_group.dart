import 'package:mineral/api.dart';

/// A choice of a [RadioGroup].
final class RadioGroupOption({
  required final String label,
  required final String value,
  final String? description,
  final bool? isDefault,
}) {
  /// Creates a radio group option.
  ///
  /// [label], [value] and [description] are limited to 100 characters.
  /// Throws an [ArgumentError] when a limit is exceeded.
  this {
    if (label.isEmpty || label.length > 100) {
      throw ArgumentError.value(label, 'label', 'must be 1-100 characters');
    }
    if (value.isEmpty || value.length > 100) {
      throw ArgumentError.value(value, 'value', 'must be 1-100 characters');
    }
    if (description != null && description!.length > 100) {
      throw ArgumentError.value(
        description,
        'description',
        'must be at most 100 characters',
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'value': value,
      if (description != null) 'description': description,
      if (isDefault != null) 'default': isDefault,
    };
  }
}

/// A modal component to pick exactly one option out of 2 to 10.
///
/// It must be placed inside a [Label]. On submit, the handler receives the
/// selected value as a `String?`, `null` when nothing is selected.
final class RadioGroup(
  final String customId, {
  required final List<RadioGroupOption> options,
  final bool? isRequired,
}) implements ModalComponent {
  ComponentType get type => ComponentType.radioGroup;

  /// Creates a radio group.
  ///
  /// Throws an [ArgumentError] when [customId] is not 1-100 characters or
  /// when [options] does not hold between 2 and 10 entries.
  this {
    if (customId.isEmpty || customId.length > 100) {
      throw ArgumentError.value(
        customId,
        'customId',
        'must be 1-100 characters',
      );
    }
    if (options.length < 2 || options.length > 10) {
      throw ArgumentError.value(
        options.length,
        'options',
        'must hold between 2 and 10 entries',
      );
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'custom_id': customId,
      'options': options.map((e) => e.toJson()).toList(),
      if (isRequired != null) 'required': isRequired,
    };
  }
}
