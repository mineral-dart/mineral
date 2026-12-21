import 'package:mineral/api.dart';

final class TextDisplay implements MessageComponent, ModalComponent {
  ComponentType get type => ComponentType.textDisplay;

  final String _content;

  TextDisplay(this._content);

  /// The markdown text displayed by the component.
  String get content => _content;

  @override
  Map<String, dynamic> toJson() {
    return {'type': type.value, 'content': _content};
  }
}
