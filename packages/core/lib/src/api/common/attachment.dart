import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/enhanced_enum.dart';

/// Flags describing an [Attachment], combined as a bitfield by Discord.
enum AttachmentFlag(@override final int value) implements EnhancedEnum<int> {
  isClip(1 << 0),
  isThumbnail(1 << 1),
  isRemix(1 << 2),
  isSpoiler(1 << 3),
  containsExplicitContent(1 << 4),
  isAnimated(1 << 5),
  containsGoreContent(1 << 6),
  containsSelfHarmContent(1 << 7),
}

/// A file attached to a message, or uploaded through an attachment option.
final class const Attachment({
  required final Snowflake id,
  required final String filename,
  required final int size,
  required final String url,
  required final String proxyUrl,
  final String? title,
  final String? description,
  final String? contentType,
  final int? height,
  final int? width,
  final bool isEphemeral = false,
  final double? durationSecs,
  final String? waveform,
  final List<AttachmentFlag> flags = const [],
}) with ValueEquality {
  @override
  List<Object?> get values => [
    id,
    filename,
    size,
    url,
    proxyUrl,
    title,
    description,
    contentType,
    height,
    width,
    isEphemeral,
    durationSecs,
    waveform,
    flags.toSet(),
  ];

  /// Whether the attachment is marked as a spoiler, by flag or by a
  /// `SPOILER_` filename prefix.
  bool get isSpoiler =>
      flags.contains(AttachmentFlag.isSpoiler) ||
      filename.startsWith('SPOILER_');

  /// Builds an [Attachment] from a raw Discord attachment object.
  factory fromJson(Map<String, dynamic> json) {
    final rawFlags = json['flags'] as int? ?? 0;

    return Attachment(
      id: Snowflake.parse(json['id']),
      filename: json['filename'] as String,
      title: json['title'] as String?,
      description: json['description'] as String?,
      contentType: json['content_type'] as String?,
      size: json['size'] as int,
      url: json['url'] as String,
      proxyUrl: json['proxy_url'] as String,
      height: json['height'] as int?,
      width: json['width'] as int?,
      isEphemeral: json['ephemeral'] as bool? ?? false,
      durationSecs: (json['duration_secs'] as num?)?.toDouble(),
      waveform: json['waveform'] as String?,
      flags: List.unmodifiable(
        AttachmentFlag.values.where((flag) => rawFlags & flag.value != 0),
      ),
    );
  }

  /// Builds the attachments of a raw Discord `attachments` array.
  static List<Attachment> listFromJson(Object? json) {
    if (json is! List) {
      return const [];
    }

    return List.unmodifiable(
      json.map((e) => Attachment.fromJson(e as Map<String, dynamic>)),
    );
  }

  /// Writes the attachment back as a raw Discord attachment object.
  Map<String, dynamic> toJson() {
    return {
      'id': id.value,
      'filename': filename,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (contentType != null) 'content_type': contentType,
      'size': size,
      'url': url,
      'proxy_url': proxyUrl,
      if (height != null) 'height': height,
      if (width != null) 'width': width,
      if (isEphemeral) 'ephemeral': true,
      if (durationSecs != null) 'duration_secs': durationSecs,
      if (waveform != null) 'waveform': waveform,
      if (flags.isNotEmpty)
        'flags': flags.fold<int>(0, (acc, flag) => acc | flag.value),
    };
  }
}
