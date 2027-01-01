import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum MfaLevel(@override final int value) implements EnhancedEnum<int> {
  none(0),
  elevated(1),
  unknown(-1),
}
