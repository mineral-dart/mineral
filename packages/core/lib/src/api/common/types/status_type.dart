import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum StatusType(@override final String value) implements EnhancedEnum<String> {
  online('online'),
  idle('idle'),
  doNotDerange('dnd'),
  offline('offline'),
  unknown('unknown'),
}
