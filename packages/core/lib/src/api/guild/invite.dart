import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class Invite({
  required final EntityContext _ctx,
  required final InviteType type,
  required final String code,
  required final Duration maxAge,
  required final int maxUses,
  required final bool isTemporary,

  /// The user who created the invite, when Discord reports one.
  ///
  /// Null for vanity-url invites, which have no inviter at all. Do not
  /// substitute a placeholder id here: [resolveInviter] turns it into a real
  /// `GET /users/{id}` call, so a fabricated snowflake becomes a 404 against
  /// Discord rather than an honest absence.
  final Snowflake? inviterId,

  /// When the invite was created, when Discord reports it.
  ///
  /// Null on the base invite object returned by `GET /invites/{code}` —
  /// `created_at` only appears on the Invite Metadata extension used by the
  /// guild and channel invite *list* endpoints.
  final DateTime? createdAt,
  final Snowflake? guildId,
  final Snowflake? channelId,
  final DateTime? expiresAt,
}) with EntityEquality {
  @override
  Object get identity => code;

  @override
  List<Object?> get values => [
    type,
    code,
    maxAge,
    maxUses,
    isTemporary,
    inviterId,
    createdAt,
    guildId,
    channelId,
    expiresAt,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  Future<User?> resolveInviter() async {
    if (inviterId == null) {
      return null;
    }

    return _datastore.user.get(inviterId!.value);
  }

  Future<T?> resolveChannel<T extends Channel>() async {
    if (channelId == null) {
      return null;
    }

    return _datastore.channel.get<T>(channelId!.value);
  }

  Future<InviteMetadata?> resolveMetadata({bool force = false}) {
    return _datastore.invite.getExtrasMetadata(code, force: force);
  }

  Future<void> delete({String? reason}) {
    return _datastore.invite.delete(code, reason: reason);
  }

  /// Lists the users allowed to accept this invite.
  Future<List<Snowflake>> fetchTargetUsers() =>
      _datastore.invite.fetchTargetUsers(code);

  /// Replaces the users allowed to accept this invite with [userIds].
  Future<void> updateTargetUsers(List<Object> userIds) =>
      _datastore.invite.updateTargetUsers(code, userIds);

  /// Allows [userId] to accept this invite.
  Future<void> addTargetUser(Object userId) =>
      _datastore.invite.addTargetUser(code, userId);

  /// Stops [userId] from accepting this invite.
  Future<void> removeTargetUser(Object userId) =>
      _datastore.invite.removeTargetUser(code, userId);

  /// Allows every user of [userIds] to accept this invite, 1000 at most.
  Future<void> bulkAddTargetUsers(List<Object> userIds) =>
      _datastore.invite.bulkAddTargetUsers(code, userIds);

  /// Stops every user of [userIds] from accepting this invite, 1000 at most.
  Future<void> bulkRemoveTargetUsers(List<Object> userIds) =>
      _datastore.invite.bulkRemoveTargetUsers(code, userIds);

  /// Reads the progress of the job processing this invite's target users CSV.
  Future<InviteTargetUsersJobStatus> fetchTargetUsersJobStatus() =>
      _datastore.invite.fetchTargetUsersJobStatus(code);
}

final class InviteMetadata({
  final int approximateMemberCount = 0,
  final int approximatePresenceCount = 0,
});

enum InviteType(final int value) {
  guild(0),
  privateGroup(1),
  friend(2),
  unknown(-1);

  factory of(int value) {
    return values.firstWhere((e) => e.value == value, orElse: () => unknown);
  }
}

enum InviteTargetType(final int value) {
  unknown(-1),
  stream(0),
  embededApplication(1);

  factory of(int value) {
    return values.firstWhere((e) => e.value == value, orElse: () => unknown);
  }
}
