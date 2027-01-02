import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class MessageEmbedFooter({
  required final String text,
  required final String? iconUrl,
  required final String? proxyIconUrl,
}) with ValueEquality {
  @override
  List<Object?> get values => [text, iconUrl, proxyIconUrl];

  this {
    expectOrThrow(
      text.length <= 2048,
      message: 'Text must be 2048 or fewer in length',
    );
  }

  Object toJson() {
    return {'text': text, 'icon_url': iconUrl, 'proxy_icon_url': proxyIconUrl};
  }

  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedFooter(
      text: json['text'] as String,
      iconUrl: json['icon_url'] as String?,
      proxyIconUrl: json['proxy_icon_url'] as String?,
    );
  }
}
