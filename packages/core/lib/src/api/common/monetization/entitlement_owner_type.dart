import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum EntitlementOwnerType(@override final int value)
    implements EnhancedEnum<int> {
  guild(1),
  user(2);

  static EntitlementOwnerType from(int value) =>
      EntitlementOwnerType.values.firstWhere(
        (e) => e.value == value,
        orElse: () =>
            throw ArgumentError('Unknown EntitlementOwnerType value: $value'),
      );
}
