import '../payloads/permission_bits.dart';
import '../payloads/test_payloads.dart';
import '../recorders/bot_actions.dart';
import '../recorders/recorded_action.dart';

/// Backing store of the test bot's Discord state.
///
/// It holds two kinds of entries: the ones a test seeded, and the ones a
/// simulator provided on its own so the REST layer can answer (the invoking
/// member, a default channel). `seededOnly` lookups ignore the second kind.
final class SeedStore(BotActions actions) {
  final Map<String, TestUser> _users = {};
  final Map<String, TestGuild> _guilds = {};
  final Map<String, TestRole> _roles = {};
  final Map<String, TestChannel> _channels = {};
  final Map<String, TestMember> _members = {};
  final Map<String, Map<String, dynamic>> _channelJson = {};
  final Set<(Map<String, Object>, String)> _provided = {};

  this {
    actions.onAction(_apply);
  }

  void seed({
    List<TestUser> users = const [],
    List<TestGuild> guilds = const [],
    List<TestRole> roles = const [],
    List<TestChannel> channels = const [],
    List<TestMember> members = const [],
  }) {
    for (final u in users) {
      _put(_users, u.id, u, provided: false);
    }
    for (final g in guilds) {
      _put(_guilds, g.id, g, provided: false);
    }
    for (final r in roles) {
      _put(_roles, r.id, r, provided: false);
    }
    for (final c in channels) {
      _put(_channels, c.id, c, provided: false);
    }
    for (final m in members) {
      _put(_members, _memberKey(m.guildId, m.id), m, provided: false);
      _put(_users, m.user.id, m.user, provided: true);
    }
  }

  void provide({
    List<TestUser> users = const [],
    List<TestGuild> guilds = const [],
    List<TestRole> roles = const [],
    List<TestChannel> channels = const [],
    List<TestMember> members = const [],
  }) {
    for (final u in users) {
      _put(_users, u.id, u, provided: true);
    }
    for (final g in guilds) {
      _put(_guilds, g.id, g, provided: true);
    }
    for (final r in roles) {
      _put(_roles, r.id, r, provided: true);
    }
    for (final c in channels) {
      _put(_channels, c.id, c, provided: true);
    }
    for (final m in members) {
      _put(_members, _memberKey(m.guildId, m.id), m, provided: true);
      _put(_users, m.user.id, m.user, provided: true);
    }
  }

  TestUser? user(String id, {bool seededOnly = false}) =>
      _get(_users, id, seededOnly);

  TestGuild? guild(String id, {bool seededOnly = false}) =>
      _get(_guilds, id, seededOnly);

  TestRole? role(String id, {bool seededOnly = false}) =>
      _get(_roles, id, seededOnly);

  TestChannel? channel(String id, {bool seededOnly = false}) =>
      _get(_channels, id, seededOnly);

  TestMember? member(String guildId, String id, {bool seededOnly = false}) =>
      _get(_members, _memberKey(guildId, id), seededOnly);

  /// The raw payload of a channel, with what the bot created or edited.
  Map<String, dynamic>? channelJson(String id) =>
      _channelJson[id] ?? _channels[id]?.toRawJson();

  List<Map<String, dynamic>> channelJsonsOf(String guildId) => [
    for (final c in channelsOf(guildId)) channelJson(c.id)!,
  ];

  /// Stores a channel the bot created or edited through REST. A channel
  /// that is not already seeded counts as provided, not seeded.
  void storeChannel(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final seeded = _channels.containsKey(id) && !_isProvided(_channels, id);
    _channels[id] = TestChannel(
      id: id,
      name: json['name'] as String? ?? '',
      guildId: json['guild_id'] as String?,
      type: json['type'] as int? ?? 0,
    );
    _channelJson[id] = json;
    if (!seeded) {
      _provided.add((_channels, id));
    }
  }

  Map<String, dynamic>? removeChannel(String id) {
    final removed = channelJson(id);
    _channels.remove(id);
    _channelJson.remove(id);
    _provided.remove((_channels, id));
    return removed;
  }

  /// The permission bitfield of [member] in [guild], without the overwrites of
  /// the channels.
  int permissionsOf(TestGuild guild, TestMember member) {
    if (guild.ownerId == member.id) {
      return allPermissionBits;
    }
    final granted = [
      ...member.roles,
      ?role(guild.id),
    ].fold(0, (bits, role) => bits | bitsOf(role.permissions));
    return isAdministrator(granted) ? allPermissionBits : granted;
  }

  List<TestRole> rolesOf(String guildId) =>
      _roles.values.where((r) => r.guildId == guildId).toList(growable: false);

  List<TestChannel> channelsOf(String guildId) => _channels.values
      .where((c) => c.guildId == guildId)
      .toList(growable: false);

  List<TestMember> membersOf(String guildId, {bool seededOnly = false}) =>
      _members.entries
          .where((e) => e.value.guildId == guildId)
          .where((e) => !seededOnly || !_isProvided(_members, e.key))
          .map((e) => e.value)
          .toList(growable: false);

  String _memberKey(String guildId, String memberId) => '$guildId|$memberId';

  bool _isProvided(Map<String, Object> table, String key) =>
      _provided.contains((table, key));

  T? _get<T extends Object>(Map<String, T> table, String key, bool seededOnly) {
    if (seededOnly && _isProvided(table, key)) {
      return null;
    }
    return table[key];
  }

  void _put<T extends Object>(
    Map<String, T> table,
    String key,
    T value, {
    required bool provided,
  }) {
    if (!provided) {
      table[key] = value;
      _provided.remove((table, key));
      return;
    }
    if (!table.containsKey(key)) {
      table[key] = value;
      _provided.add((table, key));
    }
  }

  void _removeMember(String guildId, String memberId) {
    final key = _memberKey(guildId, memberId);
    _members.remove(key);
    _provided.remove((_members, key));
  }

  void _apply(RecordedAction action) {
    switch (action) {
      case RoleAssigned():
        final key = _memberKey(action.guildId, action.memberId);
        final member = _members[key];
        final role = _roles[action.roleId];
        if (member != null && role != null && !member.roles.contains(role)) {
          _members[key] = member.withRoles([...member.roles, role]);
        }
      case RoleRemoved():
        final key = _memberKey(action.guildId, action.memberId);
        final member = _members[key];
        if (member != null) {
          _members[key] = member.withRoles(
            member.roles.where((r) => r.id != action.roleId).toList(),
          );
        }
      case MemberEdited():
        final key = _memberKey(action.guildId, action.memberId);
        final member = _members[key];
        if (member != null) {
          _members[key] = member.withChanges(action.changes);
        }
      case GuildEdited():
        final guild = _guilds[action.guildId];
        if (guild != null) {
          _guilds[action.guildId] = guild.withChanges(action.changes);
        }
      case RoleEdited():
        final role = _roles[action.roleId];
        if (role != null) {
          _roles[action.roleId] = role.withChanges(action.changes);
        }
      case MemberBanned():
        _removeMember(action.guildId, action.memberId);
      case MemberKicked():
        _removeMember(action.guildId, action.memberId);
      case MemberUnbanned():
      case ChannelCreated():
      case ChannelUpdated():
      case ChannelDeleted():
      case ChannelPermissionChange():
      case ThreadMemberChange():
      case SentMessage():
      case InteractionReply():
      case AutocompleteAnswer():
      case ModalShown():
      case MessageEdited():
      case MessageDeleted():
        break;
    }
  }
}
