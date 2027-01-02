import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel_permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/components/component_context_base.dart';
import 'package:mineral/src/domains/components/modal/modal_context.dart';

final class GuildModalContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required super.ctx,
  @override required final Member member,

  /// The permissions of the bot and of the invoking user in each channel picked
  /// in the modal, by channel id.
  final Map<Snowflake, ChannelPermissions> channelPermissions = const {},
  super.details,
}) extends ComponentContextBase implements ModalContext {
  @override
  Snowflake get guildId => member.guildId;

  @override
  Future<Guild> resolveGuild({bool force = false}) =>
      ctx.datastore.guild.getOrFail(guildId, force: force);

  static Future<GuildModalContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final data = payload['data'] as Map<String, dynamic>;
    final member = await InteractionPayload(
      marshaller,
      datastore,
      payload,
    ).member;
    return GuildModalContext(
      ctx: ctx,
      customId: data['custom_id'] as String,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      member: member!,
      channelPermissions: InteractionPayload.channelPermissionsOf(payload),
    );
  }
}
