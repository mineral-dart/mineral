import 'package:mineral/api.dart';

enum AutoModerationEventType(@override final int value)
    implements EnhancedEnum<int> {
  messageSend(1),
  memberUpdate(2),
  unknown(-1),
}
