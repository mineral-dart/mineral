import 'package:mineral/src/api/common/snowflake.dart';

/// Ephemeral data of a channel, received in response to a channel info
/// request.
final class ChannelInfo {
  /// The channel id.
  final Snowflake channelId;

  /// The voice channel status, if any.
  final String? status;

  /// When the voice session started, if one is running.
  final DateTime? voiceStartTime;

  ChannelInfo({required this.channelId, this.status, this.voiceStartTime});
}
