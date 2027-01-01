import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum MessageReferenceType(@override final int value)
    implements EnhancedEnum<int> {
  /// A standard reply message reference (type 0).
  default_(0),

  /// A forwarded message reference (type 1).
  forward(1),
}
