import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';

/// The interaction a guard has to let through or refuse.
final class GuardedInteraction with InteractionDetailsMixin {
  /// The name of the command, `shop.buy` for a sub-command, or the custom id of
  /// the component.
  final String name;

  @override
  final InteractionDetails details;

  GuardedInteraction(this.name, this.details);

  Snowflake get userId => details.userId;

  /// The guild of the interaction, `null` in a direct message.
  Snowflake? get guildId => details.guildId;

  Snowflake? get channelId => details.channelId;

  /// The permissions of the member in the channel of the interaction, `null` in
  /// a direct message.
  Permissions? get permissions => details.permissions;

  /// The roles of the member, empty in a direct message.
  List<Snowflake> get roleIds => details.roleIds;
}
