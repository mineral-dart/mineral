/// Sealed hierarchy describing every observable side-effect a Mineral bot can
/// produce during a test. Each variant captures just enough context to make
/// human-readable assertions ergonomic — see `bot.actions.*` and the
/// matchers library.
sealed class RecordedAction {
  const RecordedAction();
}

/// A message sent into a channel via `channel.send(...)`.
final class SentMessage extends RecordedAction {
  final String channelId;
  final String? content;
  final List<Map<String, dynamic>> components;

  const SentMessage({
    required this.channelId,
    required this.content,
    required this.components,
  });

  @override
  String toString() => 'SentMessage(channel: $channelId, content: $content)';
}

/// A reply produced by a slash command or component handler: the reply
/// itself, a deferral (`wait()`, with no content), an edit of the reply or a
/// followup.
final class InteractionReply extends RecordedAction {
  final String interactionId;
  final String token;
  final String? content;
  final bool ephemeral;
  final List<Map<String, dynamic>> components;

  /// Whether the callback edits the message the component sits on
  /// (`UPDATE_MESSAGE`) instead of sending a new one.
  final bool isUpdate;

  const InteractionReply({
    required this.interactionId,
    required this.token,
    required this.content,
    required this.ephemeral,
    required this.components,
    this.isUpdate = false,
  });

  @override
  String toString() =>
      'InteractionReply(content: $content, ephemeral: $ephemeral)';
}

/// A modal opened in response to an interaction.
final class ModalShown extends RecordedAction {
  final String interactionId;
  final String token;
  final String customId;
  final String? title;

  const ModalShown({
    required this.interactionId,
    required this.token,
    required this.customId,
    required this.title,
  });

  @override
  String toString() => 'ModalShown(customId: $customId)';
}

/// A member ban produced by `guild.members.ban(...)`.
final class MemberBanned extends RecordedAction {
  final String guildId;
  final String memberId;
  final String? reason;
  final Duration? deleteSince;

  const MemberBanned({
    required this.guildId,
    required this.memberId,
    required this.reason,
    required this.deleteSince,
  });

  @override
  String toString() => 'MemberBanned(member: $memberId, reason: $reason)';
}

/// A member update produced by `member.edit(...)`, `member.exclude(...)`,
/// `member.unExclude(...)` and the other methods that change a member.
final class MemberEdited extends RecordedAction {
  final String guildId;
  final String memberId;

  /// The values sent to Discord, under their Discord names.
  final Map<String, dynamic> changes;
  final String? reason;

  const MemberEdited({
    required this.guildId,
    required this.memberId,
    required this.changes,
    required this.reason,
  });

  @override
  String toString() => 'MemberEdited(member: $memberId, changes: $changes)';
}

/// A role assignment produced by `member.roles.add(...)`.
final class RoleAssigned extends RecordedAction {
  final String guildId;
  final String memberId;
  final String roleId;
  final String? reason;

  const RoleAssigned({
    required this.guildId,
    required this.memberId,
    required this.roleId,
    required this.reason,
  });

  @override
  String toString() => 'RoleAssigned(member: $memberId, role: $roleId)';
}

/// A role removal produced by `member.roles.remove(...)`.
final class RoleRemoved extends RecordedAction {
  final String guildId;
  final String memberId;
  final String roleId;
  final String? reason;

  const RoleRemoved({
    required this.guildId,
    required this.memberId,
    required this.roleId,
    required this.reason,
  });
}

/// A message edit produced by `message.update(...)`.
final class MessageEdited extends RecordedAction {
  final String channelId;
  final String messageId;
  final String? content;

  const MessageEdited({
    required this.channelId,
    required this.messageId,
    required this.content,
  });
}

/// A message deletion produced by `message.delete(...)`.
final class MessageDeleted extends RecordedAction {
  final String channelId;
  final String messageId;

  const MessageDeleted({required this.channelId, required this.messageId});
}

/// A member kick produced by `member.kick(...)`.
final class MemberKicked extends RecordedAction {
  final String guildId;
  final String memberId;
  final String? reason;

  const MemberKicked({
    required this.guildId,
    required this.memberId,
    required this.reason,
  });

  @override
  String toString() => 'MemberKicked(member: $memberId, reason: $reason)';
}

/// A ban lifted with `DELETE /guilds/{id}/bans/{id}`.
final class MemberUnbanned extends RecordedAction {
  final String guildId;
  final String memberId;
  final String? reason;

  const MemberUnbanned({
    required this.guildId,
    required this.memberId,
    required this.reason,
  });

  @override
  String toString() => 'MemberUnbanned(member: $memberId, reason: $reason)';
}

/// A channel created with `guild.channels.create(...)`.
final class ChannelCreated extends RecordedAction {
  final String guildId;

  /// The id the test Discord generated for the new channel.
  final String channelId;
  final String? name;
  final int? type;
  final String? parentId;

  /// The overwrites sent to Discord, as raw maps.
  final List<Map<String, dynamic>> permissionOverwrites;
  final String? reason;

  const ChannelCreated({
    required this.guildId,
    required this.channelId,
    required this.name,
    required this.type,
    required this.parentId,
    required this.permissionOverwrites,
    required this.reason,
  });

  @override
  String toString() => 'ChannelCreated(channel: $channelId, name: $name)';
}

/// A channel edit sent with `PATCH /channels/{id}`.
final class ChannelUpdated extends RecordedAction {
  final String channelId;

  /// The values sent to Discord, under their Discord names.
  final Map<String, dynamic> changes;
  final String? reason;

  const ChannelUpdated({
    required this.channelId,
    required this.changes,
    required this.reason,
  });

  @override
  String toString() => 'ChannelUpdated(channel: $channelId, changes: $changes)';
}

/// A channel deleted with `channel.delete(...)`.
final class ChannelDeleted extends RecordedAction {
  final String channelId;
  final String? reason;

  const ChannelDeleted({required this.channelId, required this.reason});

  @override
  String toString() => 'ChannelDeleted(channel: $channelId, reason: $reason)';
}

/// A change of the permission overwrites of a channel.
sealed class ChannelPermissionChange extends RecordedAction {
  final String channelId;
  final String targetId;

  const ChannelPermissionChange({
    required this.channelId,
    required this.targetId,
  });
}

/// An overwrite set with `PUT /channels/{id}/permissions/{id}`.
final class ChannelPermissionSet extends ChannelPermissionChange {
  /// `0` for a role, `1` for a member.
  final int type;

  /// The raw permission bitfields, as strings.
  final String allow;
  final String deny;

  const ChannelPermissionSet({
    required super.channelId,
    required super.targetId,
    required this.type,
    required this.allow,
    required this.deny,
  });

  @override
  String toString() =>
      'ChannelPermissionSet(channel: $channelId, target: $targetId)';
}

/// An overwrite removed with `DELETE /channels/{id}/permissions/{id}`.
final class ChannelPermissionRemoved extends ChannelPermissionChange {
  const ChannelPermissionRemoved({
    required super.channelId,
    required super.targetId,
  });

  @override
  String toString() =>
      'ChannelPermissionRemoved(channel: $channelId, target: $targetId)';
}

/// A change of the members of a thread.
sealed class ThreadMemberChange extends RecordedAction {
  final String channelId;
  final String userId;

  const ThreadMemberChange({required this.channelId, required this.userId});
}

/// A member added to a thread.
final class ThreadMemberAdded extends ThreadMemberChange {
  const ThreadMemberAdded({required super.channelId, required super.userId});

  @override
  String toString() => 'ThreadMemberAdded(thread: $channelId, user: $userId)';
}

/// A member removed from a thread.
final class ThreadMemberRemoved extends ThreadMemberChange {
  const ThreadMemberRemoved({required super.channelId, required super.userId});

  @override
  String toString() => 'ThreadMemberRemoved(thread: $channelId, user: $userId)';
}
