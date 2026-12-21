import 'package:mineral/api.dart';

final class Container implements MessageComponent {
  ComponentType get type => ComponentType.container;

  final Color? _color;
  final bool? _spoiler;
  final MessageBuilder? _components;

  Container(this._color, this._spoiler, this._components);

  /// The accent color of the container.
  Color? get color => _color;

  /// Whether the container is blurred as a spoiler.
  bool get spoiler => _spoiler ?? false;

  /// The components inside the container.
  List<MessageComponent> get components => _components?.components ?? const [];

  @override
  Map<String, dynamic> toJson() {
    final components = _components?.build() ?? [];

    if (components.any((e) => e['type'] == ComponentType.container.value)) {
      throw FormatException('Container cannot contain another container');
    }

    return {
      'type': type.value,
      'accent_color': _color?.toInt(),
      'spoiler': _spoiler ?? false,
      'components': components,
    };
  }
}
