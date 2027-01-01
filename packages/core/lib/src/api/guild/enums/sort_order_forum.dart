import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum SortOrderType(@override final int value) implements EnhancedEnum<int> {
  lastedActivity(0),
  creationDate(1),
  unknown(-1),
}
