import 'package:mineral/src/api/guild/moderation/action_metadata.dart';
import 'package:mineral/src/api/guild/moderation/enums/action_type.dart';

final class Action({
  required final ActionType type,
  final ActionMetadata? metadata,
});
