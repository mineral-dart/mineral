import 'package:mineral/api.dart';

/// A "…" button that opens a menu of 1 to 8 actions, in groups.
///
/// It is placed next to buttons or as the accessory of a section. A click on
/// an item is received like a click on a button with the same custom id.
final class OverflowMenu implements MessageComponent {
  ComponentType get type => ComponentType.overflowMenu;

  final List<OverflowMenuGroup> groups;

  /// Creates a menu with one group.
  factory OverflowMenu(List<MenuActionItem> items) =>
      OverflowMenu.groups([OverflowMenuGroup(items)]);

  /// Creates a menu with a separator between each of the [groups].
  ///
  /// Throws an [ArgumentError] when [groups] is empty or holds more than
  /// 8 items in total.
  OverflowMenu.groups(List<OverflowMenuGroup> groups)
    : groups = List.unmodifiable(groups) {
    final count = groups.fold(0, (sum, group) => sum + group.items.length);
    if (count == 0 || count > 8) {
      throw ArgumentError.value(count, 'groups', 'must hold 1-8 items in all');
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'groups': [for (final group in groups) group.toJson()],
    };
  }
}

/// A group of actions in an [OverflowMenu], with an optional title.
final class OverflowMenuGroup {
  final String? label;
  final List<MenuActionItem> items;

  /// Throws an [ArgumentError] when [items] is empty or [label] is not 1-80
  /// characters.
  OverflowMenuGroup(List<MenuActionItem> items, {this.label})
    : items = List.unmodifiable(items) {
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'must not be empty');
    }
    if (label case final value? when value.isEmpty || value.length > 80) {
      throw ArgumentError.value(value, 'label', 'must be 1-80 characters');
    }
  }

  Map<String, dynamic> toJson() {
    return {
      if (label != null) 'label': label,
      'components': [for (final item in items) item.toJson()],
    };
  }
}

enum MenuActionStyle {
  normal(1),
  danger(2),
  link(3);

  final int value;
  const MenuActionStyle(this.value);
}

/// An action of an [OverflowMenu].
final class MenuActionItem implements Component {
  ComponentType get type => ComponentType.menuActionItem;

  final MenuActionStyle style;
  final String label;

  /// The custom id sent on click, `null` for a link.
  final String? customId;

  /// The address opened on click, `null` unless the item is a link.
  final String? url;

  final String? description;
  final PartialEmoji? emoji;
  final bool isDisabled;

  MenuActionItem._(
    this.style, {
    required this.label,
    this.customId,
    this.url,
    this.description,
    this.emoji,
    this.isDisabled = false,
  }) {
    if (label.isEmpty || label.length > 80) {
      throw ArgumentError.value(label, 'label', 'must be 1-80 characters');
    }
    if (customId case final value? when value.isEmpty || value.length > 100) {
      throw ArgumentError.value(value, 'customId', 'must be 1-100 characters');
    }
    if (url case final value? when value.isEmpty || value.length > 512) {
      throw ArgumentError.value(value, 'url', 'must be 1-512 characters');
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

  factory MenuActionItem(
    String customId, {
    required String label,
    String? description,
    PartialEmoji? emoji,
    bool isDisabled = false,
  }) => MenuActionItem._(
    MenuActionStyle.normal,
    customId: customId,
    label: label,
    description: description,
    emoji: emoji,
    isDisabled: isDisabled,
  );

  /// Creates an item shown in red, for an action that cannot be undone.
  factory MenuActionItem.danger(
    String customId, {
    required String label,
    String? description,
    PartialEmoji? emoji,
    bool isDisabled = false,
  }) => MenuActionItem._(
    MenuActionStyle.danger,
    customId: customId,
    label: label,
    description: description,
    emoji: emoji,
    isDisabled: isDisabled,
  );

  /// Creates an item that opens [url]. The bot does not receive the click.
  factory MenuActionItem.link(
    String url, {
    required String label,
    String? description,
    PartialEmoji? emoji,
    bool isDisabled = false,
  }) => MenuActionItem._(
    MenuActionStyle.link,
    url: url,
    label: label,
    description: description,
    emoji: emoji,
    isDisabled: isDisabled,
  );

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'style': style.value,
      'label': label,
      if (customId != null) 'custom_id': customId,
      if (url != null) 'url': url,
      if (description != null) 'description': description,
      if (emoji != null) 'emoji': emoji!.toJson(),
      if (isDisabled) 'disabled': true,
    };
  }
}
