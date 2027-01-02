import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class MessageEmbedField({
  required final String name,
  required final String value,
  final bool inline = false,
}) with ValueEquality {
  @override
  List<Object?> get values => [name, value, inline];

  this {
    expectOrThrow(
      name.length <= 256,
      message: 'Name must be 256 or fewer in length',
    );
    expectOrThrow(
      value.length <= 1024,
      message: 'Value must be 1024 or fewer in length',
    );
  }

  Object toJson() {
    return {'name': name, 'value': value, 'inline': inline};
  }

  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedField(
      name: json['name'] as String,
      value: json['value'] as String,
      inline: json['inline'] as bool,
    );
  }
}
