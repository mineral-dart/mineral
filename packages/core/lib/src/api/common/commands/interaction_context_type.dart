import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum InteractionContextType(@override final int value)
    implements EnhancedEnum<int> {
  guild(0),
  botDm(1),
  privateChannel(2),
  unknown(-1);

  @Deprecated('Use botDm instead.')
  static const botPrivate = botDm;
}
