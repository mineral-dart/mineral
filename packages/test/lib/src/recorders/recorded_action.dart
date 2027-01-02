import 'package:mineral/api.dart' show Choice;

/// Sealed hierarchy describing every observable side-effect a Mineral bot can
/// produce during a test. Each variant captures just enough context to make
/// human-readable assertions ergonomic — see `bot.actions.*` and the
/// matchers library.
sealed class const RecordedAction();

/// A message sent into a channel via `channel.send(...)`.
final class const SentMessage({
  required final String channelId,
  required final String? content,
  required final List<Map<String, dynamic>> components,
}) extends RecordedAction {
  @override
  String toString() => 'SentMessage(channel: $channelId, content: $content)';
}

/// A reply produced by a slash command or component handler: the reply
/// itself, a deferral (`wait()`, with no content), an edit of the reply or a
/// followup.
final class const InteractionReply({
  required final String interactionId,
  required final String token,
  required final String? content,
  required final bool ephemeral,
  required final List<Map<String, dynamic>> components,

  /// Whether the callback edits the message the component sits on
  /// (`UPDATE_MESSAGE`) instead of sending a new one.
  final bool isUpdate = false,
}) extends RecordedAction {
  @override
  String toString() =>
      'InteractionReply(content: $content, ephemeral: $ephemeral)';
}

/// The choices proposed to a member who types in a command option.
final class const AutocompleteAnswer({
  required final String interactionId,
  required final String token,
  required final List<Choice> choices,
}) extends RecordedAction {
  @override
  String toString() =>
      'AutocompleteAnswer(choices: ${choices.map((c) => c.name).toList()})';
}

/// A modal opened in response to an interaction.
final class const ModalShown({
  required final String interactionId,
  required final String token,
  required final String customId,
  required final String? title,
}) extends RecordedAction {
  @override
  String toString() => 'ModalShown(customId: $customId)';
}

/// A member ban produced by `guild.members.ban(...)`.
final class const MemberBanned({
  required final String guildId,
  required final String memberId,
  required final String? reason,
  required final Duration? deleteSince,
}) extends RecordedAction {
  @override
  String toString() => 'MemberBanned(member: $memberId, reason: $reason)';
}

/// A member update produced by `member.edit(...)`, `member.exclude(...)`,
/// `member.unExclude(...)` and the other methods that change a member.
final class const MemberEdited({
  required final String guildId,
  required final String memberId,

  /// The values sent to Discord, under their Discord names.
  required final Map<String, dynamic> changes,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'MemberEdited(member: $memberId, changes: $changes)';
}

/// A guild update produced by `guild.setName(...)` and the other setters.
final class const GuildEdited({
  required final String guildId,

  /// The values sent to Discord, under their Discord names.
  required final Map<String, dynamic> changes,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'GuildEdited(guild: $guildId, changes: $changes)';
}

/// A role update produced by `role.setName(...)`, `role.update(...)` and the
/// other setters.
final class const RoleEdited({
  required final String guildId,
  required final String roleId,

  /// The values sent to Discord, under their Discord names.
  required final Map<String, dynamic> changes,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'RoleEdited(role: $roleId, changes: $changes)';
}

/// A role assignment produced by `member.roles.add(...)`.
final class const RoleAssigned({
  required final String guildId,
  required final String memberId,
  required final String roleId,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'RoleAssigned(member: $memberId, role: $roleId)';
}

/// A role removal produced by `member.roles.remove(...)`.
final class const RoleRemoved({
  required final String guildId,
  required final String memberId,
  required final String roleId,
  required final String? reason,
}) extends RecordedAction;

/// A message edit produced by `message.update(...)`.
final class const MessageEdited({
  required final String channelId,
  required final String messageId,
  required final String? content,
}) extends RecordedAction;

/// A message deletion produced by `message.delete(...)`.
final class const MessageDeleted({
  required final String channelId,
  required final String messageId,
}) extends RecordedAction;

/// A member kick produced by `member.kick(...)`.
final class const MemberKicked({
  required final String guildId,
  required final String memberId,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'MemberKicked(member: $memberId, reason: $reason)';
}

/// A ban lifted with `DELETE /guilds/{id}/bans/{id}`.
final class const MemberUnbanned({
  required final String guildId,
  required final String memberId,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'MemberUnbanned(member: $memberId, reason: $reason)';
}

/// A channel created with `guild.channels.create(...)`.
final class const ChannelCreated({
  required final String guildId,

  /// The id the test Discord generated for the new channel.
  required final String channelId,
  required final String? name,
  required final int? type,
  required final String? parentId,

  /// The overwrites sent to Discord, as raw maps.
  required final List<Map<String, dynamic>> permissionOverwrites,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'ChannelCreated(channel: $channelId, name: $name)';
}

/// A channel edit sent with `PATCH /channels/{id}`.
final class const ChannelUpdated({
  required final String channelId,

  /// The values sent to Discord, under their Discord names.
  required final Map<String, dynamic> changes,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'ChannelUpdated(channel: $channelId, changes: $changes)';
}

/// A channel deleted with `channel.delete(...)`.
final class const ChannelDeleted({
  required final String channelId,
  required final String? reason,
}) extends RecordedAction {
  @override
  String toString() => 'ChannelDeleted(channel: $channelId, reason: $reason)';
}

/// A change of the permission overwrites of a channel.
sealed class const ChannelPermissionChange({
  required final String channelId,
  required final String targetId,
}) extends RecordedAction;

/// An overwrite set with `PUT /channels/{id}/permissions/{id}`.
final class const ChannelPermissionSet({
  required super.channelId,
  required super.targetId,

  /// `0` for a role, `1` for a member.
  required final int type,

  /// The raw permission bitfields, as strings.
  required final String allow,
  required final String deny,
}) extends ChannelPermissionChange {
  @override
  String toString() =>
      'ChannelPermissionSet(channel: $channelId, target: $targetId)';
}

/// An overwrite removed with `DELETE /channels/{id}/permissions/{id}`.
final class const ChannelPermissionRemoved({
  required super.channelId,
  required super.targetId,
}) extends ChannelPermissionChange {
  @override
  String toString() =>
      'ChannelPermissionRemoved(channel: $channelId, target: $targetId)';
}

/// A change of the members of a thread.
sealed class const ThreadMemberChange({
  required final String channelId,
  required final String userId,
}) extends RecordedAction;

/// A member added to a thread.
final class const ThreadMemberAdded({
  required super.channelId,
  required super.userId,
}) extends ThreadMemberChange {
  @override
  String toString() => 'ThreadMemberAdded(thread: $channelId, user: $userId)';
}

/// A member removed from a thread.
final class const ThreadMemberRemoved({
  required super.channelId,
  required super.userId,
}) extends ThreadMemberChange {
  @override
  String toString() => 'ThreadMemberRemoved(thread: $channelId, user: $userId)';
}
