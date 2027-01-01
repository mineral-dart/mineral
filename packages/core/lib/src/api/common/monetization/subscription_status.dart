import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum SubscriptionStatus(@override final int value)
    implements EnhancedEnum<int> {
  active(0),
  inactive(1),
  ending(2);

  static SubscriptionStatus from(int value) =>
      SubscriptionStatus.values.firstWhere(
        (e) => e.value == value,
        orElse: () =>
            throw ArgumentError('Unknown SubscriptionStatus value: $value'),
      );
}
