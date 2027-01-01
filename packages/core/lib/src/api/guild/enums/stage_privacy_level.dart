import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum StagePrivacyLevel(@override final int value) implements EnhancedEnum<int> {
  public(1),
  guildOnly(2),
}
