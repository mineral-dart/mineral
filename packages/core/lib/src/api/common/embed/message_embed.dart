import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/embed/message_embed_assets.dart';
import 'package:mineral/src/api/common/embed/message_embed_field.dart';
import 'package:mineral/src/api/common/embed/message_embed_provider.dart';
import 'package:mineral/src/api/common/embed/message_embed_type.dart';
import 'package:mineral/src/api/common/entity_equality.dart';

final class MessageEmbed({
  final String? title,
  final String? description,
  final String? url,
  final DateTime? timestamp,
  final MessageEmbedAssets? assets,
  final List<MessageEmbedField>? fields,
  final MessageEmbedType? type,
  final MessageEmbedProvider? provider,
  final Color? color,
}) with ValueEquality {
  @override
  List<Object?> get values => [
    title,
    description,
    url,
    timestamp,
    assets,
    fields,
    type,
    provider,
    color,
  ];
}
