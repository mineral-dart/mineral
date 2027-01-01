import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum PremiumTier(@override final int value) implements EnhancedEnum<int> {
  none(0),
  classic(1),
  game(2),
  basic(3),
  unknown(-1),
}
