import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class Emoji(
  final Snowflake guildId, {
  required final EntityContext _ctx,
  required Snowflake id,
  required String name,
  required final Map<Snowflake, Role> roles,
  required final bool managed,
  required final bool available,
  required bool animated,
}) extends PartialEmoji {
  DataStoreContract get _datastore => _ctx.datastore;

  this : super(id, name, animated);

  /// Update image
  /// ```dart
  /// await emoji.setImage(Image.fromFile('path/to/file.png'));
  /// ```
  Future<void> setImage(Image image, {String? reason}) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'image': image.base64},
    );
  }

  /// Update name
  /// ```dart
  /// await emoji.setName('New Emoji Name');
  /// ```
  Future<void> setName(String name, {String? reason}) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'name': name.replaceAll(' ', '_')},
    );
  }

  /// Update roles
  /// ```dart
  /// await emoji.setRole(['1091121140090535956']);
  /// ```
  Future<void> setRoles(List<Snowflake> roles, {String? reason}) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {'roles': roles.map((element) => element.value).toList()},
    );
  }

  /// Add role
  /// ```dart
  /// await emoji.addRole('1091121140090535956');
  /// ```
  Future<void> addRole(Object role, {String? reason}) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {
        'roles': [
          ...roles.keys.map((e) => e.value),
          Snowflake.parse(role).value,
        ],
      },
    );
  }

  /// Remove role
  /// ```dart
  /// await emoji.removeRole('1091121140090535956');
  /// ```
  Future<void> removeRole(Object role, {String? reason}) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {
        'roles': roles.keys
            .map((e) => e.value)
            .where((e) => e != Snowflake.parse(role).value)
            .toList(),
      },
    );
  }

  /// Update an emoji.
  /// ```dart
  /// await emoji.update(name: 'New Emoji Name');
  /// ```
  Future<void> update({
    String? name,
    Image? image,
    List<Snowflake> roles = const [],
    String? reason,
  }) async {
    await _datastore.emoji.update(
      id: id!.value,
      guildId: guildId.value,
      reason: reason,
      payload: {
        if (name != null) 'name': name.replaceAll(' ', '_'),
        if (image != null) 'image': image.base64,
        if (roles.isNotEmpty) 'roles': roles,
      },
    );
  }

  /// Delete an emoji.
  /// ```dart
  /// await emoji.delete();
  /// ```
  Future<void> delete({String? reason}) {
    return switch (id) {
      Snowflake(:final value) => _datastore.emoji.delete(
        guildId.value,
        value,
        reason: reason,
      ),
      _ => throw Exception('Unknown emoji id: $id'),
    };
  }
}
