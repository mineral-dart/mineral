import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/selects/select_context_base.dart';

final class PrivateSelectContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required super.messageId,
  required super.channelId,
  required super.ctx,

  /// The user who made the selection.
  @override required final User user,
  super.details,
}) extends SelectContextBase {
  @override
  Future<PrivateMessage?> resolveMessage({bool force = false}) async {
    if (messageId == null || channelId == null) {
      return null;
    }

    return ctx.datastore.message.get<PrivateMessage>(
      channelId!,
      messageId!,
      force: force,
    );
  }

  static Future<PrivateSelectContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final user = await InteractionPayload(marshaller, datastore, payload).user;
    return PrivateSelectContext(
      ctx: ctx,
      customId:
          (payload['data'] as Map<String, dynamic>)['custom_id'] as String,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      user: user!,
      messageId: Snowflake.nullable(
        (payload['message'] as Map<String, dynamic>)['id'] as String?,
      ),
      channelId: Snowflake.nullable(payload['channel_id'] as String?),
    );
  }
}
