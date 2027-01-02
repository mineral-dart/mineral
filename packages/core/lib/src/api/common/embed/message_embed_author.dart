import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class MessageEmbedAuthor({
  required final String name,
  required final String? url,
  required final String? iconUrl,
  required final String? proxyIconUrl,
}) with ValueEquality {
  @override
  List<Object?> get values => [name, url, iconUrl, proxyIconUrl];

  this {
    expectOrThrow(
      name.length <= 256,
      message: 'Author name must be 256 or fewer in length',
    );
  }

  Object toJson() {
    return {
      'name': name,
      'url': url,
      'icon_url': iconUrl,
      'proxy_icon_url': proxyIconUrl,
    };
  }

  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedAuthor(
      name: json['name'] as String,
      url: json['url'] as String?,
      iconUrl: json['icon_url'] as String?,
      proxyIconUrl: json['proxy_icon_url'] as String?,
    );
  }
}
