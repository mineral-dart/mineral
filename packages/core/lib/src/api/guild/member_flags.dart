import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/guild/enums/member_flag.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class MemberFlagsManager {
  final EntityContext _ctx;
  final List<MemberFlag> _flags;

  @Deprecated('Never set by Mineral. Use member.resolveServer() instead.')
  late final Guild guild;

  /// The member these flags belong to, set when the [Member] is built.
  late Member member;

  MemberPartContract get _memberMethods => _ctx.datastore.member;

  List<MemberFlag> get list => _flags;

  int get _bitfield => _flags.fold(0, (acc, element) => acc | element.value);

  MemberFlagsManager(this._flags, {required EntityContext ctx}) : _ctx = ctx;

  /// Allow the member to bypass verification.
  ///
  /// ```dart
  /// await member.flags.allowBypassVerification(reason: 'Testing');
  /// ```
  Future<void> allowBypassVerification({String? reason}) =>
      _memberMethods.update(
        guildId: member.guildId.value,
        memberId: member.id.value,
        payload: {'flags': _bitfield | MemberFlag.bypassedVerification.value},
        reason: reason,
      );

  /// Disallow the member to bypass verification.
  ///
  /// ```dart
  /// await member.flags.disallowBypassVerification(reason: 'Testing');
  /// ```
  Future<void> disallowBypassVerification({String? reason}) =>
      _memberMethods.update(
        guildId: member.guildId.value,
        memberId: member.id.value,
        payload: {'flags': _bitfield & ~MemberFlag.bypassedVerification.value},
        reason: reason,
      );

  /// Sync the member's flags.
  ///
  /// ```dart
  /// await member.flags.sync([MemberFlag.bypassedVerification], reason: 'Testing');
  /// ```
  Future<void> sync(List<MemberFlag> flags, {String? reason}) {
    final currentFlags = flags.fold(0, (acc, element) => acc + element.value);

    return _memberMethods.update(
      guildId: member.guildId.value,
      memberId: member.id.value,
      payload: {'flags': currentFlags},
      reason: reason,
    );
  }
}
