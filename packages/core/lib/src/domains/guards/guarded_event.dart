import 'package:mineral/src/domains/components/component_context_base.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/types/listenable_event.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/domains/guards/run_guards.dart';

const Set<Event> _componentEvents = {
  .guildButtonClick,
  .guildModalSubmit,
  .guildChannelSelect,
  .guildRoleSelect,
  .guildMemberSelect,
  .guildMentionableSelect,
  .guildTextSelect,
  .privateButtonClick,
  .privateModalSubmit,
  .privateUserSelect,
  .privateMentionableSelect,
  .privateTextSelect,
};

bool isComponentEvent(Object? instance) =>
    instance is ListenableEvent && _componentEvents.contains(instance.event);

/// The handler of [event], called only when its guards let the member through.
Function guardedHandlerOf(ListenableEvent event) {
  final handler = event.handler;
  if (event is! Guarded) {
    return handler;
  }

  final guards = List<Guard>.unmodifiable((event as Guarded).guards);
  return (dynamic payload) async {
    final context = payload.ctx as ComponentContextBase;
    if (await runComponentGuards(guards, context)) {
      await handler(payload);
    }
  };
}
