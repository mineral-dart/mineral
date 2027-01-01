import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel_permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

final class GuildCommandContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.ctx,
  required final Member member,
  @override required final Snowflake guildId,

  /// The permissions of the bot and of the invoking user in each channel picked
  /// as an option, by channel id.
  final Map<Snowflake, ChannelPermissions> channelPermissions = const {},
  super.details,
}) extends CommandContext {
  /// Reads the guild from the cache, then from Discord.
  ///
  /// ```dart
  /// final guild = await ctx.resolveServer();
  /// ```
  @override
  Future<Guild> resolveServer({bool force = false}) =>
      ctx.datastore.guild.getOrFail(guildId, force: force);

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

    return GuildCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      member: member,
      guildId: Snowflake.parse(payload['guild_id']),
      channelPermissions: InteractionPayload.channelPermissionsOf(payload),
    );
  }
}
