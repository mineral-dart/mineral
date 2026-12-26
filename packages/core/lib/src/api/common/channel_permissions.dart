import 'package:mineral/src/api/common/permissions.dart';

/// What the bot and the invoking user may do in a channel picked in an
/// interaction, as computed by Discord.
///
/// ```dart
/// final channel = options.require<GuildTextChannel>('channel');
/// final permissions = ctx.channelPermissions[channel.id];
/// if (permissions?.bot?.has(Permission.sendMessages) ?? false) {
///   await channel.send(message);
/// }
/// ```
final class ChannelPermissions {
  /// The permissions of the bot, `null` when Discord does not send them.
  final Permissions? bot;

  /// The permissions of the invoking user, `null` when Discord does not send
  /// them.
  final Permissions? user;

  const ChannelPermissions({this.bot, this.user});
}
