import 'package:mineral/api.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';

final class PrivateButtonContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required super.channelId,
  required super.messageId,
  required super.ctx,

  /// The user who clicked the button.
  @override required final User user,
  super.details,
}) extends ButtonContextBase {
  @override
  Future<PrivateMessage?> resolveMessage({bool force = false}) => ctx
      .datastore
      .message
      .get<PrivateMessage>(channelId, messageId, force: force);
}
