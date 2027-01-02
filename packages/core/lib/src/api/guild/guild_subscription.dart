import 'package:mineral/src/api/common/premium_tier.dart';
import 'package:mineral/src/api/common/value_equality.dart';

final class GuildSubscription({
  required final PremiumTier tier,
  required final int? subscriptionCount,
  required final bool hasEnabledProgressBar,
}) with ValueEquality {
  @override
  List<Object?> get values => [tier, subscriptionCount, hasEnabledProgressBar];
}
