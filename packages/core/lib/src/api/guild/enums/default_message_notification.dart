import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum DefaultMessageNotification(@override final int value)
    implements EnhancedEnum<int> {
  allMessages(0),
  onlyMentions(1),
  unknown(-1),
}
