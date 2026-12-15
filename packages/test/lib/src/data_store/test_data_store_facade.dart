import '../payloads/test_payloads.dart';
import 'seed_store.dart';

/// In-memory data store exposed via `bot.dataStore`.
///
/// Two responsibilities:
///   * accept seed data via [seed]; the bot's REST calls are answered from it
///   * stay consistent with the observed REST traffic (e.g. role assignments
///     mutate the seeded member's roles)
///
/// This is intentionally separate from Mineral's runtime [DataStoreContract]
/// — that contract makes HTTP calls; this one is what tests assert against.
/// It only shows what the test seeded: the entries a simulator provides on
/// its own (the invoking member, a default channel) stay out of it.
final class TestDataStoreFacade {
  final SeedStore _store;

  TestDataStoreFacade(this._store);

  /// Seeds users, guilds, roles, channels and members; the REST layer answers
  /// `GET` requests from this data.
  void seed({
    List<TestUser> users = const [],
    List<TestGuild> guilds = const [],
    List<TestRole> roles = const [],
    List<TestChannel> channels = const [],
    List<TestMember> members = const [],
  }) => _store.seed(
    users: users,
    guilds: guilds,
    roles: roles,
    channels: channels,
    members: members,
  );

  /// Returns the seeded member with the given id in the given guild.
  ///
  /// Throws [StateError] if the member is unknown — tests must seed before
  /// asserting.
  TestMember member(String id, {required TestGuild in_}) {
    final m = _store.member(in_.id, id, seededOnly: true);
    if (m == null) {
      throw StateError('No seeded member with id "$id" in guild "${in_.id}"');
    }
    return m;
  }

  /// Returns every seeded member in the given guild.
  List<TestMember> members({required TestGuild in_}) =>
      _store.membersOf(in_.id, seededOnly: true);

  /// Returns the seeded user with the given id, or null.
  TestUser? user(String id) => _store.user(id, seededOnly: true);

  TestGuild? guild(String id) => _store.guild(id, seededOnly: true);

  TestRole? role(String id) => _store.role(id, seededOnly: true);

  TestChannel? channel(String id) => _store.channel(id, seededOnly: true);
}
