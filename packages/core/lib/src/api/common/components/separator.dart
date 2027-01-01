import 'package:mineral/api.dart';

enum SeparatorSize(final int value) {
  small(1),
  large(2),
}

final class Separator(final bool _show, final SeparatorSize _spacing)
    implements MessageComponent {
  ComponentType get type => ComponentType.separator;

  /// Whether a visual divider is displayed.
  bool get divider => _show;

  /// The padding around the separator.
  SeparatorSize get spacing => _spacing;

  @override
  Map<String, dynamic> toJson() {
    return {'type': type.value, 'divider': _show, 'spacing': _spacing.value};
  }
}
