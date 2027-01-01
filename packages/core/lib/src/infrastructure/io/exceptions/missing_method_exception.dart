import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class MissingMethodException(super.message)
    extends RecoverableMineralException;
