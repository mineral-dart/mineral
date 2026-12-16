import 'package:mineral/src/api/common/types/enhanced_enum.dart';

/// Flags carried by a channel in its `flags` bitfield.
enum ChannelFlag implements EnhancedEnum<int> {
  /// The thread is pinned to the top of its parent forum or media channel.
  pinned(1 << 1),

  /// A tag is required to be set when creating a thread in a forum channel.
  requireTag(1 << 4),

  /// The download options are hidden for media channel attachments.
  hideMediaDownloadOptions(1 << 15),

  /// The channel is hidden from the bot and only its structure is exposed.
  obfuscated(1 << 17),

  /// Attachments of the channel are marked as spoilers.
  spoiler(1 << 21);

  @override
  final int value;

  const ChannelFlag(this.value);
}
