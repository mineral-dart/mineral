import 'package:mineral/api.dart';

import 'events_command.dart';
import 'scheduled_event_announce.dart';

final class ScheduledEventsProvider(final Client _client) extends Provider {
  this {
    _client
      ..register<EventsCommand>(EventsCommand.new)
      ..register<ScheduledEventAnnounce>(ScheduledEventAnnounce.new);
  }
}
