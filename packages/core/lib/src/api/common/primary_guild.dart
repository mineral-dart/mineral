import 'package:mineral/src/api/common/snowflake.dart';

/// The guild whose server tag a user displays next to their name.
final class PrimaryGuild {
  /// The id of the guild the tag comes from.
  final Snowflake? guildId;

  /// Whether the user displays the tag, `null` when Discord cleared it.
  final bool? isEnabled;

  /// The text of the server tag.
  final String? tag;

  /// The hash of the server tag badge.
  final String? badge;

  const PrimaryGuild({this.guildId, this.isEnabled, this.tag, this.badge});

  /// Builds a [PrimaryGuild] from the raw Discord `primary_guild` object.
  factory PrimaryGuild.fromJson(Map<String, dynamic> json) => PrimaryGuild(
    guildId: Snowflake.nullable(json['identity_guild_id']),
    isEnabled: json['identity_enabled'] as bool?,
    tag: json['tag'] as String?,
    badge: json['badge'] as String?,
  );

  /// Writes the raw Discord `primary_guild` object.
  Map<String, dynamic> toJson() => {
    'identity_guild_id': guildId?.value,
    'identity_enabled': isEnabled,
    'tag': tag,
    'badge': badge,
  };
}
