import 'package:mineral/src/domains/events/event.dart';

final class const InternalEventParams(
  final Event event,
  final Object payload,
  final bool Function(String?)? constraint,
);
