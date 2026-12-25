import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/image_asset.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class MemberManager {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake _guildId;

  MemberManager(this._guildId, {required EntityContext ctx}) : _ctx = ctx;

  /// Fetch the guild's channels.
  /// ```dart
  /// final members = await guild.members.fetch();
  /// print(members.humans);
  /// print(members.bots);
  /// ```
  Future<MemberRecord> fetch({bool force = false}) async {
    final members = await _datastore.member.fetch(_guildId.value, force);
    return MemberRecord(members);
  }

  /// Get a member by its id, or `null` when it does not exist.
  /// ```dart
  /// final member = await guild.members.get('1091121140090535956');
  /// ```
  Future<Member?> get(String id, {bool force = false}) =>
      _datastore.member.get(_guildId.value, id, force).nullIfNotFound();

  /// Update the current member of the guild.
  /// ```dart
  /// await guild.members.updateCurrent(nickname: 'Mineral', bio: 'Hello');
  /// ```
  Future<Member> updateCurrent({
    String? nickname,
    Image? avatar,
    Image? banner,
    String? bio,
    String? reason,
  }) => _datastore.member.updateCurrent(
    guildId: _guildId.value,
    nickname: nickname,
    avatar: avatar,
    banner: banner,
    bio: bio,
    reason: reason,
  );
}

final class MemberRecord {
  final Map<Snowflake, Member> members;
  MemberRecord(this.members);

  Map<Snowflake, Member> get humans {
    return members.entries.where((element) => !element.value.isBot).fold({}, (
      value,
      element,
    ) {
      return {...value, element.key: element.value};
    });
  }

  Map<Snowflake, Member> get bots {
    return members.entries.where((element) => element.value.isBot).fold({}, (
      value,
      element,
    ) {
      return {...value, element.key: element.value};
    });
  }
}
