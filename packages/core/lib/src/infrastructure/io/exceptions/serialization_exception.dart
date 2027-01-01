import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

final class SerializationException(super.message)
    extends RecoverableMineralException;
