import 'package:mineral/src/api/common/entity_equality.dart';

final class const MessageEmbedImage({
  required final String url,
  required final String? proxyUrl,
  required final int? height,
  required final int? width,
}) with ValueEquality {
  @override
  List<Object?> get values => [url, proxyUrl, height, width];

  Object toJson() {
    return {
      'url': url,
      'proxy_url': proxyUrl,
      'height': height,
      'width': width,
    };
  }

  factory fromJson(Map<String, dynamic> raw) {
    return MessageEmbedImage(
      url: raw['url'] as String,
      proxyUrl: raw['proxy_url'] as String?,
      height: raw['height'] as int?,
      width: raw['width'] as int?,
    );
  }
}
