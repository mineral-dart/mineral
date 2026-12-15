import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/embed/message_embed_assets.dart';
import 'package:mineral/src/api/common/embed/message_embed_field.dart';
import 'package:mineral/src/api/common/embed/message_embed_provider.dart';
import 'package:mineral/src/api/common/embed/message_embed_type.dart';

final class MessageEmbed {
  final String? title;
  final String? description;
  final MessageEmbedType? type;
  final String? url;
  final DateTime? timestamp;
  final MessageEmbedAssets? assets;
  final MessageEmbedProvider? provider;
  final List<MessageEmbedField>? fields;
  final Color? color;

  MessageEmbed({
    this.title,
    this.description,
    this.url,
    this.timestamp,
    this.assets,
    this.fields,
    this.type,
    this.provider,
    this.color,
  });

  /// Serializes this embed to the payload Discord expects when sending a
  /// message. Unset and read-only values are omitted.
  Map<String, dynamic> toJson() {
    final footer = assets?.footer;
    final author = assets?.author;
    final image = assets?.image;
    final thumbnail = assets?.thumbnail;

    return {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (url != null) 'url': url,
      if (timestamp != null) 'timestamp': timestamp!.toUtc().toIso8601String(),
      if (color != null) 'color': color!.toInt(),
      if (footer != null)
        'footer': {
          'text': footer.text,
          if (footer.iconUrl != null) 'icon_url': footer.iconUrl,
        },
      if (image != null) 'image': {'url': image.url},
      if (thumbnail != null) 'thumbnail': {'url': thumbnail.url},
      if (author != null)
        'author': {
          'name': author.name,
          if (author.url != null) 'url': author.url,
          if (author.iconUrl != null) 'icon_url': author.iconUrl,
        },
      if (fields != null && fields!.isNotEmpty)
        'fields': fields!
            .map((f) => {'name': f.name, 'value': f.value, 'inline': f.inline})
            .toList(),
    };
  }
}
