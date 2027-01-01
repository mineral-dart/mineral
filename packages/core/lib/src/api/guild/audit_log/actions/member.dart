import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

final class MemberKickAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
  final String? reason,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberKick, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class MemberPruneAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final int deleteMemberDays,
  required final int membersRemoved,
}) extends AuditLog {
  this : super(AuditLogType.memberPrune, guildId, userId);
}

final class MemberBanAddAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
  final String? reason,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberBanAdd, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }
    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class MemberBanRemoveAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberBanRemove, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class MemberUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
  required final List<Change> changes,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberUpdate, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class MemberRoleUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
  required final List<Change> changes,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberRoleUpdate, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class MemberMoveAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
  final Snowflake? channelId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberMove, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }

  Future<Channel?> resolveChannel({bool force = false}) async {
    if (channelId == null) {
      return null;
    }

    final channel = await _datastore.channel.get(channelId!.value, force);
    return channel;
  }
}

final class MemberDisconnectAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? memberId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.memberDisconnect, guildId, userId);

  Future<Member?> resolveMember({bool force = false}) async {
    if (memberId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      memberId!.value,
      force,
    );
    return member;
  }
}

final class BotAddAuditLog({
  required Snowflake guildId,
  required Snowflake? userId,
  required super.ctx,
  required final Snowflake? botId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(AuditLogType.botAdd, guildId, userId);

  Future<Member?> resolveBot({bool force = false}) async {
    if (botId == null) {
      return null;
    }

    final member = await _datastore.member.get(
      guildId.value,
      botId!.value,
      force,
    );
    return member;
  }
}
