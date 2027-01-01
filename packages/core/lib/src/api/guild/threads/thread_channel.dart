import 'package:mineral/api.dart';

abstract interface class ThreadChannel extends Channel {
  /// Adds a user to the thread, which must not be archived.
  /// ```dart
  /// await thread.addMember(member.id);
  /// ```
  Future<void> addMember(Object userId);

  /// Removes a user from the thread, which must not be archived.
  Future<void> removeMember(Object userId);
}
