import 'package:mineral/api.dart';

enum ChannelPermissionOverwriteType(@override final int value)
    implements EnhancedEnum<int> {
  role(0),
  member(1),
  unknown(-1),
}

final class ChannelPermissionOverwrite {
  final String id;
  final ChannelPermissionOverwriteType type;
  final List<Permission> allow;
  final List<Permission> deny;

  new({
    required this.id,
    required this.type,
    this.allow = const [],
    this.deny = const [],
  });

  /// The overwrite of a role. The `@everyone` role has the id of the guild.
  /// ```dart
  /// ChannelPermissionOverwrite.role(guild.id, deny: [Permission.viewChannel]);
  /// ```
  new role(Snowflake id, {this.allow = const [], this.deny = const []})
    : id = id.value,
      type = ChannelPermissionOverwriteType.role;

  /// The overwrite of a member.
  new member(Snowflake id, {this.allow = const [], this.deny = const []})
    : id = id.value,
      type = ChannelPermissionOverwriteType.member;
}
