import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mineral/api.dart';

final class AttachedFile implements MessageComponent {
  ComponentType get type => ComponentType.file;

  MediaItem item;

  static const int _defaultMaxBytes = 25 * 1024 * 1024;

  AttachedFile._(this.item);

  /// Wraps a [MediaItem] that already references a file, such as the file
  /// component of a fetched message.
  AttachedFile(this.item);

  /// Creates an [AttachedFile] from a local file.
  ///
  /// Example:
  /// ```dart
  /// final file = File('assets/image.png');
  /// final attachedFile = AttachedFile.fromFile(file, 'image.png', spoiler: false);
  /// ```
  factory AttachedFile.fromFile(
    File file,
    String name, {
    bool? spoiler,
    String? proxyUrl,
    int? height,
    int? width,
    String? contentType,
    String? description,
  }) {
    final mediaItem = MediaItem.fromFile(
      file,
      name,
      spoiler: spoiler,
      proxyUrl: proxyUrl,
      height: height,
      width: width,
      contentType: contentType,
      description: description,
    );
    return AttachedFile._(mediaItem);
  }

  /// Creates an [AttachedFile] from [bytes] already in memory.
  ///
  /// Example:
  /// ```dart
  /// final file = AttachedFile.fromBytes(utf8.encode(report), 'report.txt');
  /// ```
  factory AttachedFile.fromBytes(
    List<int> bytes,
    String name, {
    bool? spoiler,
    String? contentType,
    String? description,
  }) {
    if (name.isEmpty) {
      throw ArgumentError("Name can't be empty.");
    }

    return AttachedFile._(
      MediaItem.fromNetwork(
        'attachment://$name',
        spoiler: spoiler,
        contentType: contentType,
        description: description,
      )..bytes = Uint8List.fromList(bytes),
    );
  }

  /// Creates an [AttachedFile] from a [MediaItem].
  ///
  /// If the [MediaItem] was created using [MediaItem.fromNetwork] and doesn't
  /// have bytes yet, this method will fetch the file from the network URL.
  /// The whole download must end within [timeout] and weigh at most
  /// [maxBytes].
  ///
  /// Example:
  /// ```dart
  /// final mediaItem = MediaItem.fromNetwork('https://example.com/image.png');
  /// final attachedFile = await AttachedFile.fromMediaItem(mediaItem);
  /// ```
  static Future<AttachedFile> fromMediaItem(
    MediaItem mediaItem, {
    Duration timeout = const Duration(seconds: 30),
    int maxBytes = _defaultMaxBytes,
  }) async {
    // If bytes are already present (e.g., from MediaItem.fromFile), use them directly
    if (mediaItem.bytes != null) {
      return AttachedFile._(mediaItem);
    }

    // If no bytes, fetch from the network URL
    final uri = Uri.parse(mediaItem.url);
    final bytes = await _download(uri, timeout, maxBytes);

    // Extract filename from the URL or use a default
    final name = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : 'file.txt';

    // Create a new MediaItem with the fetched bytes and attachment:// URL
    final media = MediaItem.fromNetwork(
      'attachment://$name',
      spoiler: mediaItem.spoiler,
      proxyUrl: mediaItem.proxyUrl,
      height: mediaItem.height,
      width: mediaItem.width,
      contentType: mediaItem.contentType,
      description: mediaItem.description,
    )..bytes = bytes;

    return AttachedFile._(media);
  }

  /// Creates an [AttachedFile] by fetching a file from a network URL.
  ///
  /// This method downloads the file from the specified [url] and prepares it
  /// for attachment to a Discord message. The file is automatically converted
  /// to use Discord's `attachment://` protocol with the provided [name].
  ///
  /// The whole download must end within [timeout] and weigh at most
  /// [maxBytes], otherwise a [TimeoutException] or an [HttpException] is thrown.
  ///
  /// Example:
  /// ```dart
  /// final attachedFile = await AttachedFile.fromNetwork(
  ///   'https://example.com/data/data.json',
  ///   'data.json',
  ///   spoiler: true,
  /// );
  ///
  /// final builder = MessageBuilder()
  ///   ..addText('Check out these datas!')
  ///   ..addFile(attachedFile);
  /// ```
  static Future<AttachedFile> fromNetwork(
    String url,
    String name, {
    bool? spoiler,
    String? proxyUrl,
    int? height,
    int? width,
    String? contentType,
    String? description,
    Duration timeout = const Duration(seconds: 30),
    int maxBytes = _defaultMaxBytes,
  }) async {
    // Fetch bytes from the network URL
    final uri = Uri.parse(url);
    final bytes = await _download(uri, timeout, maxBytes);

    // Create a MediaItem with the fetched bytes
    final media =
        MediaItem.fromNetwork(
            'attachment://$name',
            spoiler: spoiler,
            proxyUrl: proxyUrl,
            height: height,
            width: width,
            contentType: contentType,
            description: description,
          )
          ..bytes = bytes
          ..spoiler = spoiler;

    return AttachedFile._(media);
  }

  static Future<Uint8List> _download(Uri uri, Duration timeout, int maxBytes) {
    final client = http.Client();
    return _read(
      client,
      uri,
      maxBytes,
    ).timeout(timeout).whenComplete(client.close);
  }

  static Future<Uint8List> _read(
    http.Client client,
    Uri uri,
    int maxBytes,
  ) async {
    final response = await client.send(http.Request('GET', uri));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpStatusException(
        response.statusCode,
        '',
        message: 'The download answered HTTP ${response.statusCode}',
      );
    }

    final length = response.contentLength;
    if (length != null && length > maxBytes) {
      throw HttpException('File larger than $maxBytes bytes', uri: uri);
    }

    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw HttpException('File larger than $maxBytes bytes', uri: uri);
      }
    }

    return builder.takeBytes();
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      ...item.toJson(),
      'file': {'url': item.url},
    };
  }
}
