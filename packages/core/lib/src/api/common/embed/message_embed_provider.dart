import 'package:mineral/src/api/common/entity_equality.dart';

final class const MessageEmbedProvider({
  required final String? name,
  required final String? url,
}) with ValueEquality {
  @override
  List<Object?> get values => [name, url];

  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedProvider(
      name: json['name'] as String?,
      url: json['url'] as String?,
    );
  }
}
