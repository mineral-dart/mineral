import 'package:mineral/api.dart';

enum ThumbnailSize {
  /// Large, and smaller on a narrow screen. This is the default of Discord.
  largeResponsive(0),
  large(1),

  /// Medium, and smaller on a narrow screen.
  mediumResponsive(2),
  medium(3),
  small(4);

  final int value;
  const ThumbnailSize(this.value);
}

final class Thumbnail implements MessageComponent {
  ComponentType get type => ComponentType.thumbnail;
  final MediaItem media;
  final ThumbnailSize size;

  Thumbnail(this.media, {this.size = ThumbnailSize.largeResponsive});

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      if (media.bytes != null) 'bytes': media.bytes,
      'media': {
        'url': media.url,
        if (media.proxyUrl != null) 'proxy_url': media.proxyUrl,
        if (media.height != null) 'height': media.height,
        if (media.width != null) 'width': media.width,
        if (media.contentType != null) 'content_type': media.contentType,
      },
      if (media.description != null) 'description': media.description,
      if (media.spoiler != null) 'spoiler': media.spoiler,
      if (size != ThumbnailSize.largeResponsive) 'size': size.value,
    };
  }
}
