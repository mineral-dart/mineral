import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class TooManyElementException(super.message)
    extends RecoverableMineralException;
