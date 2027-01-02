import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/guild/moderation/action_metadata.dart';
import 'package:mineral/src/api/guild/moderation/enums/action_type.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class Action({
  required final ActionType type,
  final ActionMetadata? metadata,
}) with ValueEquality {
  @override
  List<Object?> get values => [type, metadata];

  factory fromJson(Map<String, dynamic> json) => Action(
    type: findInEnum(
      ActionType.values,
      json['type'],
      orElse: ActionType.unknown,
    ),
    metadata: switch (json['metadata']) {
      final Map<String, dynamic> metadata when metadata.isNotEmpty =>
        ActionMetadata.fromJson(metadata),
      _ => null,
    },
  );

  Map<String, dynamic> toJson() => {
    'type': type.value,
    'metadata': ?metadata?.toJson(),
  };
}
