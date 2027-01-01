import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';

final class Label({
  required final String label,
  required final Component component,
  final String? description,
}) implements ModalComponent {
  ComponentType get type => ComponentType.label;

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'label': label,
      'description': Helper.createOrNull(
        field: description,
        fn: () => description,
      ),
      'component': component.toJson(),
    };
  }
}
