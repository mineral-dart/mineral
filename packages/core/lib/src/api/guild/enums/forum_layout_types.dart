import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum ForumLayoutType(@override final int value) implements EnhancedEnum<int> {
  notSet(0),
  listView(1),
  galleryView(2),
  unknown(-1),
}
