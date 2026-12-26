import 'package:mineral/src/domains/common/utils/listenable.dart';

abstract interface class InteractiveComponent<T> implements Listenable {
  /// The custom id this component answers to. It can hold parameters, see
  /// `CustomIdPattern`.
  String get customId;

  T build();
}
