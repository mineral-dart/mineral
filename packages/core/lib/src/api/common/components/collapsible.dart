import 'package:mineral/api.dart';

/// A list of 1 to 10 headers that the user opens and closes.
///
/// Discord sends no interaction when an item opens or closes.
final class Collapsible implements MessageComponent {
  ComponentType get type => ComponentType.collapsible;

  final List<CollapsibleItem> items;

  /// Throws an [ArgumentError] when [items] does not hold 1 to 10 items.
  Collapsible(List<CollapsibleItem> items) : items = List.unmodifiable(items) {
    if (items.isEmpty || items.length > 10) {
      throw ArgumentError.value(items.length, 'items', 'must hold 1-10 items');
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'items': [for (final item in items) item.toJson()],
    };
  }
}

/// One header of a [Collapsible], with the content it shows once opened.
final class CollapsibleItem {
  final String label;
  final String? description;

  /// Whether the item is open when the message appears.
  final bool isExpanded;

  final MessageBuilder _builder;

  /// Throws an [ArgumentError] when [label] or [description] is not 1-100
  /// characters.
  CollapsibleItem({
    required this.label,
    required MessageBuilder builder,
    this.description,
    this.isExpanded = false,
  }) : _builder = builder {
    if (label.isEmpty || label.length > 100) {
      throw ArgumentError.value(label, 'label', 'must be 1-100 characters');
    }
    if (description case final value?
        when value.isEmpty || value.length > 100) {
      throw ArgumentError.value(
        value,
        'description',
        'must be 1-100 characters',
      );
    }
  }

  /// The components shown once the item is open.
  List<MessageComponent> get components => _builder.components;

  /// Throws a [FormatException] when the item is empty, or holds a [Container]
  /// or another [Collapsible].
  Map<String, dynamic> toJson() {
    if (components.isEmpty) {
      throw FormatException('The collapsible item "$label" is empty');
    }
    if (components.any((e) => e is Container || e is Collapsible)) {
      throw FormatException(
        'The collapsible item "$label" cannot contain a container or another '
        'collapsible',
      );
    }

    return {
      'label': label,
      if (description != null) 'description': description,
      if (isExpanded) 'expanded': true,
      'components': _builder.build(),
    };
  }
}
