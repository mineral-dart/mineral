import 'dart:async';

import 'package:mineral/src/domains/common/utils/listenable.dart';
import 'package:mineral/src/domains/scheduler/scheduled_task.dart';

/// Class form of a task handler, registered with `client.register`.
///
/// ```dart
/// final class Reminder extends TaskHandler {
///   final Client client;
///
///   Reminder(this.client);
///
///   @override
///   String get name => 'reminder';
///
///   @override
///   Future<void> handle(ScheduledTask task) async {
///     final user = await client.rest.user.get(task.data['user'], false);
///     final dm = await user?.createDm();
///     await dm?.send(MessageBuilder.text('Your event starts soon.'));
///   }
/// }
///
/// client.register<Reminder>(() => Reminder(client));
/// ```
abstract class TaskHandler implements Listenable {
  /// Name used when scheduling a task for this handler.
  String get name;

  FutureOr<void> handle(ScheduledTask task);
}
