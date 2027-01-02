import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';

/// A guild template that can be used to create a new guild.
final class const GuildTemplate({
  /// The template code (unique identifier).
  required final String code,

  /// The name of the template.
  required final String name,

  /// The number of times this template has been used.
  required final int usageCount,

  /// The id of the user who created the template.
  required final Snowflake creatorId,

  /// When this template was created.
  required final DateTime createdAt,

  /// When this template was last synced to the guild's current state.
  required final DateTime updatedAt,

  /// The id of the guild this template is based on.
  required final Snowflake sourceGuildId,

  /// The guild snapshot this template contains.
  required final Map<String, dynamic> serializedSourceGuild,

  /// The description of the template.
  final String? description,

  /// Whether the template has unsynced changes.
  final bool? isDirty,
}) with EntityEquality {
  @override
  Object get identity => code;

  @override
  List<Object?> get values => [
    code,
    name,
    usageCount,
    creatorId,
    createdAt,
    updatedAt,
    sourceGuildId,
    serializedSourceGuild,
    description,
    isDirty,
  ];

  factory fromJson(Map<String, dynamic> json) {
    return GuildTemplate(
      code: json['code'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      usageCount: json['usage_count'] as int,
      creatorId: Snowflake.parse(json['creator_id']),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      sourceGuildId: Snowflake.parse(json['source_guild_id']),
      serializedSourceGuild:
          (json['serialized_source_guild'] as Map<String, dynamic>?) ?? {},
      isDirty: json['is_dirty'] as bool?,
    );
  }
}
