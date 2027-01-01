import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum VideoQuality(@override final int value) implements EnhancedEnum<int> {
  auto(1),
  full(2),
  unknown(-1),
}
