import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class CommandNameException(super.message)
    extends RecoverableMineralException;
