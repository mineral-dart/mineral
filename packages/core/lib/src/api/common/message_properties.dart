import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/embed/message_embed.dart';
import 'package:mineral/src/api/common/message_snapshot.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/message_reference_type.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/serializer.dart';

final class MessageProperties<T extends Channel>({
  required final Snowflake id,
  required final String content,
  required final Snowflake channelId,
  required final Snowflake? authorId,
  required final Snowflake? guildId,
  required final bool authorIsBot,
  required final List<MessageEmbed> embeds,
  required final DateTime createdAt,
  required final DateTime? updatedAt,
  final String? authorName,
  final MessageReferenceType? referenceType,
  final List<MessageSnapshot> snapshots = const [],
  final List<Map<String, dynamic>> rawComponents = const [],
}) {
  /// Every field of the message that is data, compared by
  /// [EntityEquality.hasSameValues].
  List<Object?> get values => [
    id,
    content,
    channelId,
    authorId,
    guildId,
    authorIsBot,
    embeds,
    createdAt,
    updatedAt,
    authorName,
    referenceType,
    snapshots,
    rawComponents,
  ];

  factory fromJson(
    Map<String, dynamic> json, {
    required SerializerContract<MessageEmbed> embedSerializer,
    List<MessageSnapshot> snapshots = const [],
    MessageReferenceType? referenceType,
  }) {
    final embeds = List<MessageEmbed>.unmodifiable(
      (json['embeds'] as Iterable<dynamic>).map(
        (element) =>
            embedSerializer.serialize(element as Map<String, dynamic>)
                as MessageEmbed,
      ),
    );

    final rawComponents = List<Map<String, dynamic>>.unmodifiable(
      (json['components'] as Iterable<dynamic>? ?? const []).map(
        (element) => Map<String, dynamic>.from(element as Map),
      ),
    );

    return MessageProperties(
      id: Snowflake.parse(json['id']),
      content: json['content'] as String,
      channelId: Snowflake.parse(json['channel_id']),
      authorId: Snowflake.nullable(json['author_id']),
      authorName: json['author_name'] as String?,
      guildId: Snowflake.nullable(json['guild_id']),
      authorIsBot: json['author_is_bot'] as bool? ?? false,
      embeds: embeds,
      createdAt: DateTime.parse(json['timestamp'] as String),
      updatedAt: Helper.createOrNull(
        field: json['edited_timestamp'],
        fn: () => DateTime.parse(json['edited_timestamp'] as String),
      ),
      referenceType: referenceType,
      snapshots: snapshots,
      rawComponents: rawComponents,
    );
  }
}
