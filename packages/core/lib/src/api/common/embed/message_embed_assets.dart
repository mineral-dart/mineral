import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';

final class const MessageEmbedAssets({
  required final MessageEmbedImage? image,
  required final MessageEmbedImage? thumbnail,
  required final MessageEmbedImage? video,
  required final MessageEmbedFooter? footer,
  required final MessageEmbedAuthor? author,
}) with ValueEquality {
  @override
  List<Object?> get values => [image, thumbnail, video, footer, author];

  Map<String, dynamic> toJson() {
    return {
      'image': image?.toJson(),
      'thumbnail': thumbnail?.toJson(),
      'video': video?.toJson(),
      'footer': footer?.toJson(),
      'author': author?.toJson(),
    };
  }

  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedAssets(
      image: Helper.createOrNull(
        field: json['image'],
        fn: () =>
            MessageEmbedImage.fromJson(json['image'] as Map<String, dynamic>),
      ),
      thumbnail: Helper.createOrNull(
        field: json['thumbnail'],
        fn: () => MessageEmbedImage.fromJson(
          json['thumbnail'] as Map<String, dynamic>,
        ),
      ),
      video: Helper.createOrNull(
        field: json['video'],
        fn: () =>
            MessageEmbedImage.fromJson(json['video'] as Map<String, dynamic>),
      ),
      footer: Helper.createOrNull(
        field: json['footer'],
        fn: () =>
            MessageEmbedFooter.fromJson(json['footer'] as Map<String, dynamic>),
      ),
      author: Helper.createOrNull(
        field: json['author'],
        fn: () =>
            MessageEmbedAuthor.fromJson(json['author'] as Map<String, dynamic>),
      ),
    );
  }
}
