import 'package:mineral/api.dart';

final class Section implements MessageComponent {
  ComponentType get type => ComponentType.section;

  final MessageBuilder builder;
  final Button? _button;
  final Thumbnail? _thumbnail;

  Section({required this.builder, Button? button, Thumbnail? thumbnail})
    : _button = button,
      _thumbnail = thumbnail {
    if (button != null && thumbnail != null) {
      throw ArgumentError(
        'Accessory must be either a button or a thumbnail, not both.',
      );
    }
  }

  /// The text components of the section.
  List<MessageComponent> get components => builder.components;

  /// The button accessory, if any.
  Button? get button => _button;

  /// The thumbnail accessory, if any.
  Thumbnail? get thumbnail => _thumbnail;

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      if (_button != null || _thumbnail != null)
        'accessory': _button?.toJson() ?? _thumbnail?.toJson(),
      'components': builder.build(),
    };
  }
}
