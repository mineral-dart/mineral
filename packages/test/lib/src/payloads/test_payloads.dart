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
final class TestUser {
  final String id;
  final String username;
  final String discriminator;
  final bool bot;
  final String? globalName;

  const TestUser({
    required this.id,
    required this.username,
    required this.discriminator,
    required this.bot,
    required this.globalName,
  });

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
final class TestGuild {
  final String id;
  final String name;
  final String ownerId;

  const TestGuild({
    required this.id,
    required this.name,
    required this.ownerId,
  });

  Map<String, dynamic> toRawJson() => {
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

  @override
  bool operator ==(Object other) => other is TestGuild && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestGuild(id: $id, name: $name)';
}

/// A test-only stand-in for [Role].
final class TestRole {
  final String id;
  final String name;
  final String guildId;
  final int color;
  final int position;

  /// What the role allows; the members that hold it get these permissions.
  final List<Permission> permissions;

  const TestRole({
    required this.id,
    required this.name,
    required this.guildId,
    required this.color,
    required this.position,
    this.permissions = const [],
  });

  Map<String, dynamic> toRawJson() => {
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

  @override
  bool operator ==(Object other) => other is TestRole && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TestRole(id: $id, name: $name)';
}

/// A test-only stand-in for [Member].
final class TestMember {
  final String id;
  final String guildId;
  final TestUser user;
  final List<TestRole> roles;
  final String? nickname;
  final bool isMuted;
  final bool isDeafened;
  final int flags;

  /// The end of the exclusion, or `null` when the member is not excluded.
  final DateTime? excludedUntil;

  final String _joinedAt = DateTime.now().toUtc().toIso8601String();

  bool get isExcluded => excludedUntil?.isAfter(DateTime.now()) ?? false;

  TestMember({
    required this.id,
    required this.guildId,
    required this.user,
    required this.roles,
    required this.nickname,
    this.isMuted = false,
    this.isDeafened = false,
    this.flags = 0,
    this.excludedUntil,
  });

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
final class TestChannel {
  final String id;
  final String name;
  final String? guildId;
  final int type;
  final List<TestUser> recipients;

  const TestChannel({
    required this.id,
    required this.name,
    required this.guildId,
    required this.type,
    this.recipients = const [],
  });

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
