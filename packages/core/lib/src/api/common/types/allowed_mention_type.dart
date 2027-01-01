import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum AllowedMentionType(@override final String value)
    implements EnhancedEnum<String> {
  /// Controls role mentions.
  roles('roles'),

  /// Controls user mentions.
  users('users'),

  /// Controls @everyone and @here mentions.
  everyone('everyone'),
}
