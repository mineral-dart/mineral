import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/private/user.dart';

final class GuildBan {
  final User user;
  final String? reason;

  const GuildBan({required this.user, this.reason});
}

/// What Discord did with each user of a bulk ban.
final class BulkBanResult {
  final List<Snowflake> banned;

  /// The users Discord did not ban: already banned, or above the bot.
  final List<Snowflake> failed;

  const BulkBanResult({required this.banned, required this.failed});
}
