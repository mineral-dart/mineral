import 'package:mineral/api.dart';

final class ActionRow({final List<Component> components = const []})
    implements MessageComponent {
  @override
  Map<String, dynamic> toJson() {
    return {
      'type': ComponentType.actionRow.value,
      'components': components.map((e) => e.toJson()).toList(),
    };
  }
}
