import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class ServiceNotFoundException(final Type serviceType)
    extends RecoverableMineralException {
  this
    : super(
        'Service "$serviceType" is not registered in the IoC container. '
        'Make sure you call container.bind<$serviceType>(...) before '
        'resolving it.',
      );
}
