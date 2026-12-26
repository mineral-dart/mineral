import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/color.dart';
import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/role_colors.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class Role {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake id;
  final String name;
  final Color color;
  final RoleColors colors;
  final bool hoist;
  final int position;
  final bool managed;
  final bool mentionable;
  final int flags;
  final String? icon;
  final String? unicodeEmoji;
  final Permissions permissions;
  final Snowflake guildId;

  Role({
    required EntityContext ctx,
    required this.id,
    required this.name,
    required this.color,
    required this.hoist,
    required this.position,
    required this.permissions,
    required this.managed,
    required this.mentionable,
    required this.flags,
    required this.icon,
    required this.unicodeEmoji,
    required this.guildId,
    RoleColors? colors,
  }) : _ctx = ctx,
       colors = colors ?? RoleColors(primary: color);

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
  Future<void> setName(String name, {String? reason}) async {
    await _datastore.role.update(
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
  Future<void> setColor(Color color, {String? reason}) async {
    await _datastore.role.update(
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
  Future<void> setColors(RoleColors colors, {String? reason}) async {
    await _datastore.role.update(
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
  Future<void> setHoist(bool hoist, {String? reason}) async {
    await _datastore.role.update(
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
  Future<void> setUnicodeEmoji(String emoji, {String? reason}) async {
    await _datastore.role.update(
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
  Future<void> setMentionable(bool value, {String? reason}) async {
    await _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'mentionable': value},
    );
  }

  /// Update the role.
  /// ```dart
  /// await role.update(
  ///   name: 'New Role Name',
  ///   color: Color.blue_400,
  ///   reason: 'Testing');
  /// ```
  Future<void> update({
    String? name,
    Color? color,
    RoleColors? colors,
    bool? hoist,
    String? emoji,
    bool? mentionable,
    List<Permission>? permissions,
    String? reason,
  }) async {
    await _datastore.role.update(
      id: id.value,
      guildId: guildId.value,
      reason: reason,
      payload: {
        if (name != null) 'name': name,
        if (color != null) 'color': color.toInt(),
        if (colors != null) 'colors': colors.toJson(),
        if (hoist != null) 'hoist': hoist,
        if (emoji != null) 'unicode_emoji': emoji,
        if (mentionable != null) 'mentionable': mentionable,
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
  /// final guild = await role.resolveServer();
  /// ```
  Future<Guild> resolveServer({bool force = false}) =>
      _datastore.guild.get(guildId.value, force);
}
