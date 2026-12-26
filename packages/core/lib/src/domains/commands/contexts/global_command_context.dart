import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

final class GlobalCommandContext extends CommandContext {
  final User user;

  GlobalCommandContext({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.ctx,
    required this.user,
    super.channel,
    super.details,
  });

  static Future<GlobalCommandContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final user = await InteractionPayload(marshaller, datastore, payload).user;
    if (user == null) {
      throw StateError(
        'Cannot build GlobalCommandContext: interaction has neither '
        '`user` nor `member.user`',
      );
    }
    return GlobalCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      user: user,
      channel: await datastore.channel.get(
        payload['channel_id'] as String,
        false,
      ),
    );
  }
}
