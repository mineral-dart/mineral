import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/components/interactives/components/interactive_component.dart';

abstract interface class InteractiveModal
    implements InteractiveComponent<ModalBuilder> {
  FutureOr<void> handle(ModalContext ctx, ModalValues values);
}
