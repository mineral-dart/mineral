import 'package:mineral/api.dart';

final class TextDisplay(final String _content)
    implements MessageComponent, ModalComponent {
  ComponentType get type => ComponentType.textDisplay;

  /// The markdown text displayed by the component.
  String get content => _content;

  @override
  Map<String, dynamic> toJson() {
    return {'type': type.value, 'content': _content};
  }
}
