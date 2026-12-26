import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild_ban.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

/// The bans of a guild. The bot needs `Permission.banMembers`.
final class BanManager {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake _guildId;

  BanManager(this._guildId, {required EntityContext ctx}) : _ctx = ctx;

  /// Fetches at most [limit] bans, sorted by user id.
  ///
  /// Discord gives 1000 of them at a time: use [after] with the last user id to
  /// read the next ones.
  ///
  /// ```dart
  /// final bans = await guild.bans.fetch();
  /// ```
  Future<Map<Snowflake, GuildBan>> fetch({
    int? limit,
    Snowflake? before,
    Snowflake? after,
  }) => _datastore.ban.fetch(
    _guildId.value,
    limit: limit,
    before: before,
    after: after,
  );

  /// Returns `null` when the user is not banned.
  Future<GuildBan?> get(Snowflake userId) =>
      _datastore.ban.get(_guildId.value, userId.value).nullIfNotFound();

  /// Bans a user, who does not have to be in the guild.
  ///
  /// [deleteSince] removes their messages of that period, 7 days at most.
  Future<void> add(Snowflake userId, {Duration? deleteSince, String? reason}) =>
      _datastore.member.ban(
        guildId: _guildId.value,
        memberId: userId.value,
        deleteSince: deleteSince,
        reason: reason,
      );

  /// Lifts a ban.
  ///
  /// ```dart
  /// await guild.bans.remove(user.id, reason: 'Appeal accepted');
  /// ```
  Future<void> remove(Snowflake userId, {String? reason}) =>
      _datastore.ban.remove(_guildId.value, userId.value, reason: reason);

  /// Bans several users with one request for 200 users.
  ///
  /// The bot also needs `Permission.manageGuild`. Discord answers with an error
  /// when it cannot ban any of them.
  Future<BulkBanResult> addAll(
    Iterable<Snowflake> userIds, {
    Duration? deleteSince,
    String? reason,
  }) => _datastore.ban.addAll(
    _guildId.value,
    userIds,
    deleteSince: deleteSince,
    reason: reason,
  );
}
