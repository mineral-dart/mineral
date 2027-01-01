import 'package:mineral/api.dart';

enum TriggerType(@override final int value) implements EnhancedEnum<int> {
  keyword(1),
  spam(3),
  keywordPreset(4),
  mentionSpam(5),
  memberProfile(6),
  unknown(-1),
}
