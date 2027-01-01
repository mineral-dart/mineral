import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class MissingPropertyException(super.message)
    extends RecoverableMineralException;
