import 'package:mineral/api.dart';

enum ActionType(@override final int value) implements EnhancedEnum<int> {
  blockMessage(1),
  sendAlertMessage(2),
  timeout(3),
  blockMemberInteraction(4),
  unknown(-1),
}
