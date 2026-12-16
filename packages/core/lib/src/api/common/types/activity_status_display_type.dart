import 'package:mineral/src/api/common/types/enhanced_enum.dart';

/// Controls which activity field is shown in the member list status text.
enum ActivityStatusDisplayType implements EnhancedEnum<int> {
  name(0),
  state(1),
  details(2);

  @override
  final int value;

  const ActivityStatusDisplayType(this.value);

  /// Returns the type matching [value], or null when it is unknown.
  static ActivityStatusDisplayType? fromValue(int? value) {
    for (final type in values) {
      if (type.value == value) {
        return type;
      }
    }

    return null;
  }
}
