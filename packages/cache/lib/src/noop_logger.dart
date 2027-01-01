import 'package:mineral/contracts.dart';

final class const NoopLogger() implements LoggerContract {
  @override
  void trace(Object message) {}

  @override
  void fatal(Exception message) {}

  @override
  void error(String message) {}

  @override
  void warn(String message) {}

  @override
  void info(String message) {}
}
