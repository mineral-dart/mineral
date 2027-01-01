import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class InvalidComponentException(super.message)
    extends RecoverableMineralException;
