import 'package:mineral/api.dart';

enum KeywordPresetType(@override final int value) implements EnhancedEnum<int> {
  profanity(1),
  sexualContent(2),
  slurs(3),
  unknown(-1),
}
