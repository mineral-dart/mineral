import 'dart:convert' as convert;
import 'dart:io';

import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum ImageExtension implements EnhancedEnum<String> {
  png('.png'),
  jpeg('.jpeg'),
  webp('.webp'),
  avif('.avif'),
  gif('.gif'),
  lottie('.json'),
  unknown('unknown');

  @override
  final String value;

  const ImageExtension(this.value);
}

final class Image {
  final String base64;

  Image._(this.base64);

  factory Image.file(File file) {
    if (!file.existsSync()) {
      throw ArgumentError('File does not exist');
    }

    final String extension = file.path.split('.').last;
    final bytes = file.readAsBytesSync();
    final encoded = convert.base64.encode(bytes);

    return Image._('data:image/$extension;base64,$encoded');
  }
}

final class ImageAsset {
  static String get _baseUrl => 'https://cdn.discordapp.com';

  final List<String> _fragments;
  final String hash;

  ImageAsset(this._fragments, this.hash);

  String get url => '$_baseUrl/${_fragments.join('/')}/$hash.png';

  /// Builds the CDN url with the given [extension], optional [size] and
  /// the `animated` query flag.
  String makeUrl({
    ImageExtension extension = ImageExtension.png,
    int? size,
    bool animated = false,
  }) {
    if (size case int() when size < 16 || size > 4096) {
      throw ArgumentError('Size must be between 16 and 4096');
    }

    final query = [
      if (size != null) 'size=$size',
      if (animated) 'animated=true',
    ];
    final base = '$_baseUrl/${_fragments.join('/')}/$hash${extension.value}';

    return query.isEmpty ? base : '$base?${query.join('&')}';
  }

  factory ImageAsset.makeAsset(File file, {String? name}) {
    if (!file.existsSync()) {
      throw ArgumentError('File does not exist');
    }

    final hash = file.hashCode.toRadixString(16);
    final fragments = ['attachments', 'files', hash];

    return ImageAsset(fragments, hash);
  }
}
