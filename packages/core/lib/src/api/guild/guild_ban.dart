import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/private/user.dart';

final class const GuildBan({required final User user, final String? reason});

/// What Discord did with each user of a bulk ban.
final class const BulkBanResult({
  required final List<Snowflake> banned,

  /// The users Discord did not ban: already banned, or above the bot.
  required final List<Snowflake> failed,
});
