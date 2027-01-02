import 'package:mineral/api.dart';

final class AutoModerationRule({
  required final Snowflake id,
  required final Snowflake guildId,
  required final String name,
  required final Snowflake creatorId,
  required final AutoModerationEventType eventTypes,
  required final TriggerType triggerTypes,
  required final TriggerMetadata triggerMetadata,
  required final List<Action> action,
  required final bool enabled,
  required final List<Snowflake> exemptRoles,
  required final List<Snowflake> exemptChannels,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    guildId,
    name,
    creatorId,
    eventTypes,
    triggerTypes,
    triggerMetadata,
    action,
    enabled,
    exemptRoles.toSet(),
    exemptChannels.toSet(),
  ];
}
