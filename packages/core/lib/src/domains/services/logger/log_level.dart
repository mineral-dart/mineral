import 'package:logging/logging.dart';
import 'package:mineral/api.dart';

enum LogLevel(@override final String value, final Level level)
    implements EnhancedEnum<String>, Enumerable<String> {
  trace('TRACE', .FINEST),
  fatal('FATAL', .SHOUT),
  error('ERROR', .SEVERE),
  warn('WARN', .WARNING),
  info('INFO', .INFO),
  unknown('unknown', .OFF),
}
