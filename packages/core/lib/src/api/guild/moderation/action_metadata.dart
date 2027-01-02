import 'package:mineral/api.dart';

/// What an [Action] needs, depending on its [ActionType].
///
/// ```dart
/// Action(
///   type: .sendAlertMessage,
///   metadata: ActionMetadata(channelId: alerts.id),
/// );
/// Action(type: .timeout, metadata: ActionMetadata(duration: 60));
/// ```
final class ActionMetadata({
  /// The channel that gets the alert, for [ActionType.sendAlertMessage].
  final Snowflake? channelId,

  /// The seconds of the timeout, for [ActionType.timeout].
  final int? duration,

  /// What the member reads, for [ActionType.blockMessage].
  final String? customMessage,
}) with ValueEquality {
  @override
  List<Object?> get values => [channelId, duration, customMessage];

  factory fromJson(Map<String, dynamic> json) => ActionMetadata(
    channelId: Snowflake.nullable(json['channel_id']),
    duration: json['duration_seconds'] as int?,
    customMessage: json['custom_message'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'channel_id': ?channelId?.value,
    'duration_seconds': ?duration,
    'custom_message': ?customMessage,
  };
}
