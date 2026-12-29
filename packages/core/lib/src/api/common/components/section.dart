import 'package:mineral/api.dart';

final class Section implements MessageComponent {
  ComponentType get type => ComponentType.section;

  final MessageBuilder builder;
  final Button? _button;
  final Thumbnail? _thumbnail;
  final OverflowMenu? _overflowMenu;

  Section({
    required this.builder,
    Button? button,
    Thumbnail? thumbnail,
    OverflowMenu? overflowMenu,
  }) : _button = button,
       _thumbnail = thumbnail,
       _overflowMenu = overflowMenu {
    if ([button, thumbnail, overflowMenu].nonNulls.length > 1) {
      throw ArgumentError(
        'Accessory must be only one of a button, a thumbnail or an overflow '
        'menu.',
      );
    }
  }

  /// The text components of the section.
  List<MessageComponent> get components => builder.components;

  /// The button accessory, if any.
  Button? get button => _button;

  /// The thumbnail accessory, if any.
  Thumbnail? get thumbnail => _thumbnail;

  /// The overflow menu accessory, if any.
  OverflowMenu? get overflowMenu => _overflowMenu;

  @override
  Map<String, dynamic> toJson() {
    final accessory = _button ?? _thumbnail ?? _overflowMenu;
    return {
      'type': type.value,
      if (accessory != null) 'accessory': accessory.toJson(),
      'components': builder.build(),
    };
  }
}
