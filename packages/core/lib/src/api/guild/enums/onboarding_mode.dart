import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum OnboardingMode(@override final int value) implements EnhancedEnum<int> {
  default_(0),
  advanced(1),
}
