import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/premium_tier.dart';

final class GuildSubscription({
  required final PremiumTier tier,
  required final int? subscriptionCount,
  required final bool hasEnabledProgressBar,
}) with ValueEquality {
  @override
  List<Object?> get values => [tier, subscriptionCount, hasEnabledProgressBar];
}
