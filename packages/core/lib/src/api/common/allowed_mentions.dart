import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/allowed_mention_type.dart';

/// Controls which mentions of a message are allowed to ping.
///
/// Mentions that are not allowed stay rendered in the message but notify nobody.
///
/// ```dart
/// final builder = MessageBuilder.text('<@123> <@&456>')
///   ..allowedMentions = AllowedMentions(users: [Snowflake.parse('123')]);
/// ```
final class AllowedMentions {
  /// The mention types that are parsed from the content.
  final Set<AllowedMentionType> parse;

  /// The users that can be pinged, up to 100.
  final List<Snowflake> users;

  /// The roles that can be pinged, up to 100.
  final List<Snowflake> roles;

  /// Whether the author of the replied message is pinged.
  final bool repliedUser;

  /// Throws an [ArgumentError] when [parse] contains users or roles along with
  /// a non-empty [users] or [roles] list, or when a list exceeds 100 entries.
  AllowedMentions({
    Set<AllowedMentionType> parse = const {},
    List<Snowflake> users = const [],
    List<Snowflake> roles = const [],
    this.repliedUser = false,
  }) : parse = Set.unmodifiable(parse),
       users = List.unmodifiable(users),
       roles = List.unmodifiable(roles) {
    if (users.isNotEmpty && parse.contains(AllowedMentionType.users)) {
      throw ArgumentError.value(
        parse,
        'parse',
        'users cannot be parsed while a users list is provided.',
      );
    }

    if (roles.isNotEmpty && parse.contains(AllowedMentionType.roles)) {
      throw ArgumentError.value(
        parse,
        'parse',
        'roles cannot be parsed while a roles list is provided.',
      );
    }

    if (users.length > 100) {
      throw ArgumentError.value(
        users.length,
        'users',
        'At most 100 users can be allowed (received ${users.length}).',
      );
    }

    if (roles.length > 100) {
      throw ArgumentError.value(
        roles.length,
        'roles',
        'At most 100 roles can be allowed (received ${roles.length}).',
      );
    }
  }

  /// Suppresses every ping.
  const AllowedMentions.none()
    : parse = const {},
      users = const [],
      roles = const [],
      repliedUser = false;

  Map<String, dynamic> toJson() => {
    'parse': parse.map((type) => type.value).toList(),
    if (users.isNotEmpty) 'users': users.map((id) => id.value).toList(),
    if (roles.isNotEmpty) 'roles': roles.map((id) => id.value).toList(),
    'replied_user': repliedUser,
  };
}
