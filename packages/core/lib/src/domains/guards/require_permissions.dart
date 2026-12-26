import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';

/// Lets through the members who have all of [permissions] in the channel, and
/// the administrators. Refuses everyone in a direct message.
///
/// `setDefaultPermissions` hides a command, but the administrators of a guild
/// can undo it in their settings. They cannot undo this guard.
/// ```dart
/// command.addGuard(RequirePermissions([Permission.banMembers]));
/// ```
final class RequirePermissions implements Guard {
  final List<Permission> permissions;
  final MessageBuilder Function(GuardedInteraction interaction)? _refusal;

  /// [refusal] builds the message shown to the others, by default a sentence in
  /// English.
  RequirePermissions(
    this.permissions, {
    MessageBuilder Function(GuardedInteraction interaction)? refusal,
  }) : _refusal = refusal;

  @override
  MessageBuilder? check(GuardedInteraction interaction) {
    final granted = interaction.permissions;
    if (granted != null &&
        (granted.has(Permission.administrator) ||
            permissions.every(granted.has))) {
      return null;
    }

    return _refusal?.call(interaction) ??
        MessageBuilder.text('You do not have the permission to do this.');
  }
}
