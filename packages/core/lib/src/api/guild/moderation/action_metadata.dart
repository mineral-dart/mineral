import 'package:mineral/api.dart';

final class ActionMetadata({
  required final Snowflake channelId,
  required final int duration,
  final String? customMessage,
}) {
  factory fromJson(Map<String, dynamic> json) {
    return ActionMetadata(
      channelId: Snowflake.parse(json['channel_id']),
      duration: json['duration_seconds'] as int,
      customMessage: json['custom_message'] as String?,
    );
  }
}
