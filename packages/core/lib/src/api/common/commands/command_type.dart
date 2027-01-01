import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum CommandType(@override final int value) implements EnhancedEnum<int> {
  subCommand(1),
  subCommandGroup(2),
  unknown(-1),
}
