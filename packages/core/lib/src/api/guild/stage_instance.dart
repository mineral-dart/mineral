import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/enums/stage_privacy_level.dart';

/// Represents a live stage instance associated with a stage channel.
final class const StageInstance({
  /// The id of this stage instance.
  required final Snowflake id,

  /// The guild id of the associated stage channel's guild.
  required final Snowflake guildId,

  /// The id of the associated stage channel.
  required final Snowflake channelId,

  /// The topic of the stage instance (1–120 characters).
  required final String topic,

  /// The privacy level of the stage instance.
  required final StagePrivacyLevel privacyLevel,

  /// The id of the scheduled event for this stage instance, if any.
  final Snowflake? guildScheduledEventId,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    guildId,
    channelId,
    topic,
    privacyLevel,
    guildScheduledEventId,
  ];

  factory fromJson(Map<String, dynamic> json) {
    final rawPrivacyLevel = json['privacy_level'] as int;
    final privacyLevel = StagePrivacyLevel.values.firstWhere(
      (e) => e.value == rawPrivacyLevel,
      orElse: () => StagePrivacyLevel.guildOnly,
    );

    return StageInstance(
      id: Snowflake.parse(json['id']),
      guildId: Snowflake.parse(json['guild_id']),
      channelId: Snowflake.parse(json['channel_id']),
      topic: json['topic'] as String,
      privacyLevel: privacyLevel,
      guildScheduledEventId: Snowflake.nullable(
        json['guild_scheduled_event_id'],
      ),
    );
  }
}
