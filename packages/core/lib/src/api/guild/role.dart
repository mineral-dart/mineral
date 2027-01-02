import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/role_colors.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class Role({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final String name,
  required final Color color,
  required final bool hoist,
  required final int position,
  required final Permissions permissions,
  required final bool managed,
  required final bool mentionable,
  required final int flags,
  required final String? icon,
  required final String? unicodeEmoji,
  required final Snowflake guildId,
  RoleColors? colors,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    name,
    color,
    hoist,
    position,
    permissions,
    managed,
    mentionable,
    flags,
    icon,
    unicodeEmoji,
    guildId,
    colors,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  final RoleColors colors = colors ?? RoleColors(primary: color);

  /// Whether this role is higher than [other] in the list of roles.
  ///
  /// Between two roles at the same position, Discord ranks the oldest first.
  bool isAbove(Role other) => position == other.position
      ? int.parse(id.value) < int.parse(other.id.value)
      : position > other.position;

  /// Set the role's name.
  ///
  /// ```dart
  ///  await role.setName('New Role Name', reason: 'Testing');
  ///  ```
  Future<Role> setName(String name, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'name': name},
    );
  }

  /// Set the role's color.
  ///
  /// ```dart
  /// await role.setColor(Color.fromRGB(255, 0, 0), reason: 'Testing');
  /// ```
  Future<Role> setColor(Color color, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'color': color.toInt()},
    );
  }

  /// Set the role's colors, including gradient and holographic styles.
  ///
  /// ```dart
  /// await role.setColors(RoleColors(primary: Color.blue_400), reason: 'Testing');
  /// ```
  Future<Role> setColors(RoleColors colors, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'colors': colors.toJson()},
    );
  }

  /// Set the role's hoist status.
  ///
  /// ```dart
  ///  await role.setHoist(true, reason: 'Testing');
  /// ```
  Future<Role> setHoist(bool hoist, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'hoist': hoist},
    );
  }

  /// Set the role's emoji.
  ///
  /// ```dart
  /// await role.setUnicodeEmoji('👑', reason: 'Testing');
  /// ```
  Future<Role> setUnicodeEmoji(String emoji, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'unicode_emoji': emoji},
    );
  }

  /// Enable or disable the role's mentionable status.
  ///
  /// ```dart
  /// await role.setMentionable(true, reason: 'Testing');
  /// ```
  Future<Role> setMentionable(bool value, {String? reason}) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'mentionable': value},
    );
  }

  /// Updates the role. This object is not modified, the returned [Role] is.
  /// ```dart
  /// await role.update(
  ///   name: 'New Role Name',
  ///   color: Color.blue_400,
  ///   reason: 'Testing');
  /// ```
  Future<Role> update({
    String? name,
    Color? color,
    RoleColors? colors,
    bool? hoist,
    String? emoji,
    bool? mentionable,
    List<Permission>? permissions,
    String? reason,
  }) async {
    return _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {
        'name': ?name,
        if (color != null) 'color': color.toInt(),
        if (colors != null) 'colors': colors.toJson(),
        'hoist': ?hoist,
        'unicode_emoji': ?emoji,
        'mentionable': ?mentionable,
        if (permissions != null)
          'permissions': listToBitfield(permissions).toString(),
      },
    );
  }

  /// Fetch the permissions of this role combined with `@everyone`.
  /// ```dart
  /// final permissions = await role.fetchPermissions();
  /// ```
  Future<Permissions> fetchPermissions() =>
      _datastore.role.fetchPermissions(guildId.value, id.value);

  /// Fetch the permissions of this role in a channel.
  /// ```dart
  /// final permissions = await role.fetchPermissionsIn('1091121140090535956');
  /// ```
  Future<Permissions> fetchPermissionsIn(Object channelId, {bool? implicit}) =>
      _datastore.role.fetchChannelPermissions(
        channelId,
        id.value,
        implicit: implicit,
      );

  /// Delete this role.
  ///
  /// ```dart
  /// await role.delete(reason: 'Testing');
  /// ```
  Future<void> delete({String? reason}) => _datastore.role.delete(
    id: id.value,
    guildId: guildId.value,
    reason: reason,
  );

  /// Get the guild this role belongs to.
  /// ```dart
  /// final guild = await role.resolveGuild();
  /// ```
  Future<Guild> resolveGuild({bool force = false}) =>
      _datastore.guild.getOrFail(guildId.value, force: force);
}
