import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class FatalGatewayException(String message, final int code)
    extends FatalMineralException {
  this : super('Gateway error $code: $message');
}
