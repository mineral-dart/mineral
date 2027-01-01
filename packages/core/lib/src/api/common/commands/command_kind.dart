import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum CommandKind(@override final int value) implements EnhancedEnum<int> {
  chatInput(1),
  user(2),
  message(3),
  primaryEntryPoint(4),
  unknown(-1);

  factory of(int value) => values.firstWhere(
    (e) => e.value == value,
    orElse: () => CommandKind.unknown,
  );
}
