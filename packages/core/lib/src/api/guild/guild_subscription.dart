import 'package:mineral/src/api/common/premium_tier.dart';

final class GuildSubscription({
  required final PremiumTier tier,
  required final int? subscriptionCount,
  required final bool hasEnabledProgressBar,
});
