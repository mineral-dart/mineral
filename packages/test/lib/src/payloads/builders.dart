import 'package:mineral/api.dart' show Permission;

import 'test_payloads.dart';

/// Fluent builder for [TestUser].
final class TestUserBuilder {
  String? _id;
  String _username = 'test_user';
  String _discriminator = '0';
  bool _bot = false;
  String? _globalName;

  TestUserBuilder withId(String id) {
    _id = id;
    return this;
  }

  TestUserBuilder withUsername(String username) {
    _username = username;
    return this;
  }

  TestUserBuilder withDiscriminator(String discriminator) {
    _discriminator = discriminator;
    return this;
  }

  TestUserBuilder asBot() {
    _bot = true;
    return this;
  }

  TestUserBuilder withGlobalName(String name) {
    _globalName = name;
    return this;
  }

  TestUser build() => TestUser(
    id: _id ?? generateId(),
    username: _username,
    discriminator: _discriminator,
    bot: _bot,
    globalName: _globalName,
  );
}

/// Fluent builder for [TestGuild].
final class TestGuildBuilder {
  String? _id;
  String _name = 'Test Guild';
  String? _ownerId;

  TestGuildBuilder withId(String id) {
    _id = id;
    return this;
  }

  TestGuildBuilder withName(String name) {
    _name = name;
    return this;
  }

  TestGuildBuilder ownedBy(TestUser owner) {
    _ownerId = owner.id;
    return this;
  }

  TestGuild build() => TestGuild(
    id: _id ?? generateId(),
    name: _name,
    ownerId: _ownerId ?? generateId(),
  );
}

/// Fluent builder for [TestRole].
final class TestRoleBuilder {
  String? _id;
  String _name = 'role';
  String? _guildId;
  int _color = 0;
  int _position = 0;
  List<Permission> _permissions = const [];

  TestRoleBuilder withId(String id) {
    _id = id;
    return this;
  }

  TestRoleBuilder withName(String name) {
    _name = name;
    return this;
  }

  TestRoleBuilder ofGuild(TestGuild guild) {
    _guildId = guild.id;
    return this;
  }

  TestRoleBuilder withColor(int color) {
    _color = color;
    return this;
  }

  TestRoleBuilder atPosition(int position) {
    _position = position;
    return this;
  }

  /// Gives the role these permissions, replacing the previous ones.
  TestRoleBuilder withPermissions(List<Permission> permissions) {
    _permissions = List.of(permissions);
    return this;
  }

  TestRole build() {
    final guildId = _guildId;
    if (guildId == null) {
      throw StateError('TestRoleBuilder requires .ofGuild(...)');
    }
    return TestRole(
      id: _id ?? generateId(),
      name: _name,
      guildId: guildId,
      color: _color,
      position: _position,
      permissions: _permissions,
    );
  }
}

/// Fluent builder for [TestChannel].
final class TestChannelBuilder {
  String? _id;
  String _name = 'test-channel';
  String? _guildId;
  int _type = 0;

  TestChannelBuilder withId(String id) {
    _id = id;
    return this;
  }

  TestChannelBuilder withName(String name) {
    _name = name;
    return this;
  }

  TestChannelBuilder ofGuild(TestGuild guild) {
    _guildId = guild.id;
    return this;
  }

  TestChannelBuilder withType(int type) {
    _type = type;
    return this;
  }

  TestChannel build() => TestChannel(
    id: _id ?? generateId(),
    name: _name,
    guildId: _guildId,
    type: _type,
  );
}

/// Fluent builder for [TestMember].
final class TestMemberBuilder {
  String? _id;
  String? _guildId;
  TestUser? _user;
  final List<TestRole> _roles = [];
  String? _nickname;

  TestMemberBuilder withId(String id) {
    _id = id;
    return this;
  }

  TestMemberBuilder ofGuild(TestGuild guild) {
    _guildId = guild.id;
    return this;
  }

  TestMemberBuilder withUser(TestUser user) {
    _user = user;
    return this;
  }

  TestMemberBuilder withNickname(String nickname) {
    _nickname = nickname;
    return this;
  }

  TestMemberBuilder withRole(TestRole role) {
    _roles.add(role);
    return this;
  }

  TestMember build() {
    final guildId = _guildId;
    if (guildId == null) {
      throw StateError('TestMemberBuilder requires .ofGuild(...)');
    }
    final user = _user ?? TestUserBuilder().build();
    return TestMember(
      id: _id ?? user.id,
      guildId: guildId,
      user: user,
      roles: List.of(_roles),
      nickname: _nickname,
    );
  }
}

@Deprecated('Use TestUserBuilder')
typedef UserBuilder = TestUserBuilder;

@Deprecated('Use TestGuildBuilder')
typedef GuildBuilder = TestGuildBuilder;

@Deprecated('Use TestRoleBuilder')
typedef RoleBuilder = TestRoleBuilder;

@Deprecated('Use TestChannelBuilder, which does not clash with mineral')
typedef ChannelBuilder = TestChannelBuilder;

@Deprecated('Use TestMemberBuilder, which does not clash with mineral')
typedef MemberBuilder = TestMemberBuilder;
