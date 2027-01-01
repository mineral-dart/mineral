import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class MemberRoleManager {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final List<Snowflake> currentIds;
  final Snowflake _guildId;
  final Snowflake _memberId;

  MemberRoleManager(
    this.currentIds,
    this._guildId,
    this._memberId, {
    required EntityContext ctx,
  }) : _ctx = ctx;

  Future<Map<Snowflake, Role>> fetch({
    @Deprecated('It has no effect: fetch always asks Discord.')
    bool force = false,
  }) async {
    final roles = await _datastore.role.fetch(_guildId.value, force);
    return Map.fromEntries(
      roles.entries
          .where((element) => currentIds.contains(element.key))
          .map((e) => MapEntry(e.key, e.value)),
    );
  }

  /// The highest role of the member, or `null` when they only have `@everyone`.
  ///
  /// ```dart
  /// final role = await member.roles.highest();
  /// ```
  Future<Role?> highest() async => _highestOf(
    (await _datastore.role.getMany(
      _guildId.value,
      currentIds.map((id) => id.value),
    )).values,
  );

  /// Whether these roles are higher than those of [other], who is in the same
  /// guild. Reads the cached roles, and asks Discord once for those missing.
  Future<bool> isAbove(MemberRoleManager other) async {
    final roles = await _datastore.role.getMany(_guildId.value, [
      ...currentIds.map((id) => id.value),
      ...other.currentIds.map((id) => id.value),
    ]);
    final mine = _highestOf(currentIds.map((id) => roles[id]).nonNulls);
    final theirs = _highestOf(other.currentIds.map((id) => roles[id]).nonNulls);

    return mine != null && (theirs == null || mine.isAbove(theirs));
  }

  Role? _highestOf(Iterable<Role> roles) =>
      roles.isEmpty ? null : roles.reduce((a, b) => a.isAbove(b) ? a : b);

  Future<void> add(String roleId, {String? reason}) async {
    return _datastore.role.add(
      memberId: _memberId.value,
      guildId: _guildId.value,
      roleId: roleId,
      reason: reason,
    );
  }

  Future<void> remove(String roleId, {String? reason}) async {
    return _datastore.role.remove(
      memberId: _memberId.value,
      guildId: _guildId.value,
      roleId: roleId,
      reason: reason,
    );
  }

  Future<void> sync(List<String> roleIds, {String? reason}) async {
    return _datastore.role.sync(
      memberId: _memberId.value,
      guildId: _guildId.value,
      roleIds: roleIds,
      reason: reason,
    );
  }

  Future<void> clear({String? reason}) async {
    return _datastore.role.sync(
      memberId: _memberId.value,
      guildId: _guildId.value,
      roleIds: [],
      reason: reason,
    );
  }
}
