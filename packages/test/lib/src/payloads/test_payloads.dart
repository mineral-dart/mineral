/// Lightweight, framework-agnostic wrappers used by builders and recorders.
///
/// These types stand in for the corresponding Mineral domain objects (`User`,
/// `Guild`, `Member`, `Role`, `Channel`) at the boundary between user tests
/// and the framework. Simulators convert them to real Mineral types when
/// invoking command/event/component dispatchers.
library;

import 'dart:math' as math;

import 'package:mineral/api.dart' show Permission;

import 'permission_bits.dart';

final _rng = math.Random();

String generateId() {
  final hi = (_rng.nextInt(1 << 30) << 30);
  final lo = _rng.nextInt(1 << 30);
  return (hi | lo).toString();
}

/// A test-only stand-in for [User].
final class const TestUser({
  required final String id,
  required final String username,
  required final String discriminator,
  required final bool bot,
  required final String? globalName,
}) {
  Map<String, dynamic> toRawJson() => {
    'id': id,
    'username': username,
    'discriminator': discriminator,
    'global_name': globalName,
    'bot': bot,
    'avatar': null,
    'avatar_decoration_data': null,
    'banner': null,
    'accent_color': null,
    'public_flags': 0,
    'flags': 0,
  };

  @override
  bool operator ==(Object other) => other is TestUser && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestUser(id: $id, username: $username)';
}

/// A test-only stand-in for [Guild].
final class const TestGuild({
  required final String id,
  required final String name,
  required final String ownerId,

  /// What the bot edited through REST, under the Discord names.
  final Map<String, dynamic> edits = const {},
}) {
  /// Applies the body of a `PATCH /guilds/:id` request.
  TestGuild withChanges(Map<String, dynamic> changes) => TestGuild(
    id: id,
    name: changes['name'] as String? ?? name,
    ownerId: ownerId,
    edits: {...edits, ...changes},
  );

  Map<String, dynamic> get _base => {
    'id': id,
    'name': name,
    'owner_id': ownerId,
    'description': null,
    'icon': null,
    'icon_hash': null,
    'splash': null,
    'discovery_splash': null,
    'banner': null,
    'application_id': null,
    'afk_channel_id': null,
    'afk_timeout': 300,
    'widget_enabled': false,
    'verification_level': 0,
    'default_message_notifications': 0,
    'explicit_content_filter': 0,
    'roles': <dynamic>[],
    'emojis': <dynamic>[],
    'features': <dynamic>[],
    'mfa_level': 0,
    'system_channel_id': null,
    'system_channel_flags': 0,
    'rules_channel_id': null,
    'public_updates_channel_id': null,
    'safety_alerts_channel_id': null,
    'vanity_url_code': null,
    'premium_tier': 0,
    'premium_subscription_count': 0,
    'premium_progress_bar_enabled': false,
    'preferred_locale': 'en-US',
    'max_video_channel_users': 25,
    'nsfw_level': 0,
  };

  Map<String, dynamic> toRawJson() => {
    ..._base,
    ...edits,
    'id': id,
    'name': name,
    'owner_id': ownerId,
  };

  @override
  bool operator ==(Object other) => other is TestGuild && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestGuild(id: $id, name: $name)';
}

/// A test-only stand-in for [Role].
final class const TestRole({
  required final String id,
  required final String name,
  required final String guildId,
  required final int color,
  required final int position,

  /// What the role allows; the members that hold it get these permissions.
  final List<Permission> permissions = const [],

  /// What the bot edited through REST, under the Discord names.
  final Map<String, dynamic> edits = const {},
}) {
  /// Applies the body of a `PATCH /guilds/:id/roles/:id` request.
  TestRole withChanges(Map<String, dynamic> changes) {
    final bits = int.tryParse('${changes['permissions']}');
    return TestRole(
      id: id,
      name: changes['name'] as String? ?? name,
      guildId: guildId,
      color: changes['color'] as int? ?? color,
      position: changes['position'] as int? ?? position,
      permissions: bits == null
          ? permissions
          : [
              for (final p in Permission.values)
                if (p != .unknown && bits & p.value != 0) p,
            ],
      edits: {...edits, ...changes},
    );
  }

  Map<String, dynamic> get _base => {
    'id': id,
    'name': name,
    'color': color,
    'hoist': false,
    'position': position,
    'permissions': bitsOf(permissions).toString(),
    'managed': false,
    'mentionable': false,
    'flags': 0,
    'icon': null,
    'unicode_emoji': null,
    'guild_id': guildId,
  };

  Map<String, dynamic> toRawJson() => {
    ..._base,
    ...edits,
    'id': id,
    'name': name,
    'color': color,
    'position': position,
    'permissions': bitsOf(permissions).toString(),
    'guild_id': guildId,
  };

  @override
  bool operator ==(Object other) => other is TestRole && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestRole(id: $id, name: $name)';
}

/// A test-only stand-in for [Member].
final class TestMember({
  required final String id,
  required final String guildId,
  required final TestUser user,
  required final List<TestRole> roles,
  required final String? nickname,
  final bool isMuted = false,
  final bool isDeafened = false,
  final int flags = 0,

  /// The end of the exclusion, or `null` when the member is not excluded.
  final DateTime? excludedUntil,
}) {
  final String _joinedAt = DateTime.now().toUtc().toIso8601String();

  bool get isExcluded => excludedUntil?.isAfter(DateTime.now()) ?? false;

  TestMember withRoles(List<TestRole> roles) => TestMember(
    id: id,
    guildId: guildId,
    user: user,
    roles: roles,
    nickname: nickname,
    isMuted: isMuted,
    isDeafened: isDeafened,
    flags: flags,
    excludedUntil: excludedUntil,
  );

  /// Applies the body of a `PATCH /guilds/:id/members/:id` request.
  TestMember withChanges(Map<String, dynamic> changes) {
    final updated = {...toRawJson(), ...changes};
    final end = updated['communication_disabled_until'] as String?;

    return TestMember(
      id: id,
      guildId: guildId,
      user: user,
      roles: roles,
      nickname: updated['nick'] as String?,
      isMuted: updated['mute'] as bool,
      isDeafened: updated['deaf'] as bool,
      flags: updated['flags'] as int,
      excludedUntil: end == null ? null : DateTime.parse(end),
    );
  }

  Map<String, dynamic> toRawJson() => {
    'user': user.toRawJson(),
    'nick': nickname,
    'guild_id': guildId,
    'roles': roles.map((r) => r.id).toList(),
    'flags': flags,
    'avatar': null,
    'banner': null,
    'pending': false,
    'deaf': isDeafened,
    'mute': isMuted,
    'premium_since': null,
    'communication_disabled_until': excludedUntil?.toIso8601String(),
    'joined_at': _joinedAt,
  };

  @override
  bool operator ==(Object other) =>
      other is TestMember && other.id == id && other.guildId == guildId;

  @override
  int get hashCode => Object.hash(id, guildId);

  @override
  String toString() => 'TestMember(id: $id, guild: $guildId)';
}

/// A test-only stand-in for [Channel].
final class const TestChannel({
  required final String id,
  required final String name,
  required final String? guildId,
  required final int type,
  final List<TestUser> recipients = const [],
}) {
  Map<String, dynamic> toRawJson() => {
    'id': id,
    'name': name,
    if (guildId != null) 'guild_id': guildId,
    'type': type,
    'position': 0,
    'topic': null,
    'nsfw': false,
    'parent_id': null,
    'last_message_id': null,
    'permission_overwrites': <dynamic>[],
    if (guildId == null)
      'recipients': recipients.map((u) => u.toRawJson()).toList(),
  };

  @override
  bool operator ==(Object other) => other is TestChannel && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestChannel(id: $id, name: $name)';
}
