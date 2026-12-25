import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum EntitlementType implements EnhancedEnum<int> {
  purchase(1),
  premiumSubscription(2),
  developerGift(3),
  testModePurchase(4),
  freePurchase(5),
  userGift(6),
  premiumPurchase(7),
  applicationSubscription(8);

  @override
  final int value;

  const EntitlementType(this.value);

  static EntitlementType from(int value) => EntitlementType.values.firstWhere(
    (e) => e.value == value,
    orElse: () => throw ArgumentError('Unknown EntitlementType value: $value'),
  );
}
