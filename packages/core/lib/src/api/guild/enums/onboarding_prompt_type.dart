import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum OnboardingPromptType(@override final int value)
    implements EnhancedEnum<int> {
  multipleChoice(0),
  dropdown(1),
}
