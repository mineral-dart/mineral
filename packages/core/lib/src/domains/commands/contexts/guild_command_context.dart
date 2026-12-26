import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel_permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

final class GuildCommandContext extends CommandContext {
  final Member member;
  final Guild guild;

  /// The permissions of the bot and of the invoking user in each channel picked
  /// as an option, by channel id.
  final Map<Snowflake, ChannelPermissions> channelPermissions;

  GuildCommandContext({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.ctx,
    required this.member,
    required this.guild,
    super.channel,
    this.channelPermissions = const {},
    super.details,
  });

  static Future<GuildCommandContext> fromMap(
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

    if (member == null) {
      throw StateError(
        'Cannot build GuildCommandContext: interaction has no `member`',
      );
    }

    final guild = datastore.guild.get(payload['guild_id'] as String, false);
    final channel = datastore.channel.get(
      payload['channel_id'] as String,
      false,
    );
    await Future.wait([guild, channel]);

    return GuildCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      member: member,
      guild: await guild,
      channel: await channel,
      channelPermissions: InteractionPayload.channelPermissionsOf(payload),
    );
  }
}
