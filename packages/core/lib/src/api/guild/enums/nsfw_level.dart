import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum NsfwLevel(@override final int value) implements EnhancedEnum<int> {
  none(0),
  explicit(1),
  safe(2),
  ageRestricted(3),
  unknown(-1),
}
