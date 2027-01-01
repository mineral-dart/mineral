import 'package:mineral/api.dart';

enum TextInputStyle(@override final int value) implements EnhancedEnum<int> {
  short(1),
  paragraph(2),
  unknown(-1),
}

final class TextInput(
  final String customId, {
  required final TextInputStyle style,
  final int? minLength,
  final int? maxLength,
  final bool? isRequired,
  final String? value,
  final String? placeholder,
}) implements ModalComponent {
  ComponentType get type => ComponentType.textInput;

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'custom_id': customId,
      'style': style.value,
      if (minLength != null) 'min_length': minLength,
      if (maxLength != null) 'max_length': maxLength,
      if (placeholder != null) 'placeholder': placeholder,
      if (value != null) 'value': value,
      if (isRequired != null) 'required': isRequired,
    };
  }
}
