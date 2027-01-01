import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum IntegrationExpireBehavior(@override final int value)
    implements EnhancedEnum<int> {
  removeRole(0),
  kick(1),
}
