import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum ApplicationCommandPermissionType(@override final int value)
    implements EnhancedEnum<int> {
  role(1),
  user(2),
  channel(3),
}
