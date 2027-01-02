import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/selects/select_context_base.dart';

final class GuildSelectContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required super.messageId,
  required super.channelId,
  required super.ctx,

  /// The member who made the selection.
  @override required final Member member,

  /// The permissions of the bot and of the invoking user in each channel picked
  /// in the select, by channel id.
  final Map<Snowflake, ChannelPermissions> channelPermissions = const {},
  super.details,
}) extends SelectContextBase {
  @override
  Snowflake get guildId => member.guildId;

  @override
  Future<Guild> resolveGuild({bool force = false}) =>
      ctx.datastore.guild.getOrFail(guildId, force: force);

  @override
  Future<GuildMessage?> resolveMessage({bool force = false}) async {
    if (messageId == null || channelId == null) {
      return null;
    }

    return ctx.datastore.message.get<GuildMessage>(
      channelId!,
      messageId!,
      force: force,
      guildId: guildId,
    );
  }

  static Future<GuildSelectContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final member = await InteractionPayload(
      marshaller,
      datastore,
      payload,
    ).member;
    return GuildSelectContext(
      ctx: ctx,
      customId:
          (payload['data'] as Map<String, dynamic>)['custom_id'] as String,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      messageId: Snowflake.parse(
        (payload['message'] as Map<String, dynamic>)['id'],
      ),
      member: member!,
      channelId: Snowflake.parse(payload['channel_id']),
      channelPermissions: InteractionPayload.channelPermissionsOf(payload),
    );
  }
}
