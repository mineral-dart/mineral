import 'package:mineral/api.dart';

/// A choice of a [CheckboxGroup].
final class CheckboxGroupOption {
  final String label;
  final String value;
  final String? description;
  final bool? isDefault;

  /// Creates a checkbox group option.
  ///
  /// [label], [value] and [description] are limited to 100 characters.
  /// Throws an [ArgumentError] when a limit is exceeded.
  CheckboxGroupOption({
    required this.label,
    required this.value,
    this.description,
    this.isDefault,
  }) {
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

/// A modal component to pick one or many options out of 1 to 10.
///
/// It must be placed inside a [Label]. On submit, the handler receives the
/// selected values as a `List<String>`, empty when nothing is selected.
final class CheckboxGroup implements ModalComponent {
  ComponentType get type => ComponentType.checkboxGroup;

  final String customId;
  final List<CheckboxGroupOption> options;
  final int? minValues;
  final int? maxValues;
  final bool? isRequired;

  /// Creates a checkbox group.
  ///
  /// Throws an [ArgumentError] when [customId] is not 1-100 characters, when
  /// [options] does not hold between 1 and 10 entries, when [minValues] is
  /// outside 0-10 (or below 1 while the group is required), when [maxValues]
  /// is outside 1-10 or when [minValues] exceeds [maxValues].
  CheckboxGroup(
    this.customId, {
    required this.options,
    this.minValues,
    this.maxValues,
    this.isRequired,
  }) {
    if (customId.isEmpty || customId.length > 100) {
      throw ArgumentError.value(
        customId,
        'customId',
        'must be 1-100 characters',
      );
    }
    if (options.isEmpty || options.length > 10) {
      throw ArgumentError.value(
        options.length,
        'options',
        'must hold between 1 and 10 entries',
      );
    }
    final min = minValues;
    if (min != null) {
      if (min < 0 || min > 10) {
        throw ArgumentError.value(min, 'minValues', 'must be between 0 and 10');
      }
      if (min == 0 && isRequired != false) {
        throw ArgumentError.value(
          min,
          'minValues',
          'must be at least 1 unless the group is not required',
        );
      }
    }
    final max = maxValues;
    if (max != null) {
      if (max < 1 || max > 10) {
        throw ArgumentError.value(max, 'maxValues', 'must be between 1 and 10');
      }
      if (min != null && min > max) {
        throw ArgumentError.value(
          min,
          'minValues',
          'must not exceed maxValues',
        );
      }
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'custom_id': customId,
      'options': options.map((e) => e.toJson()).toList(),
      if (minValues != null) 'min_values': minValues,
      if (maxValues != null) 'max_values': maxValues,
      if (isRequired != null) 'required': isRequired,
    };
  }
}
