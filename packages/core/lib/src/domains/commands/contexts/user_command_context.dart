import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/commands/command_context.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

final class UserCommandContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.ctx,

  /// The user who invoked the command.
  required final User user,
  required final User target,

  /// The invoking member, or `null` outside a guild.
  final Member? member,
  final Member? targetMember,
  final Guild? guild,
  super.channel,
  super.details,
}) extends CommandContext {
  static Future<UserCommandContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final interaction = InteractionPayload(marshaller, datastore, payload);
    final user = await interaction.user;
    if (user == null) {
      throw StateError(
        'Cannot build UserCommandContext: interaction has neither '
        '`user` nor `member.user`',
      );
    }

    final data = payload['data'] as Map<String, dynamic>;
    final targetId = data['target_id'] as String;
    final target = await interaction.resolveUser(targetId);
    if (target == null) {
      throw StateError(
        'Cannot build UserCommandContext: target user $targetId not found',
      );
    }

    final guildId = payload['guild_id'] as String?;
    final channelId = payload['channel_id'] as String?;
    final guild = guildId != null
        ? datastore.guild.get(guildId, false)
        : Future<Guild?>.value();
    final channel = channelId != null
        ? datastore.channel.get(channelId, false)
        : Future<Channel?>.value();
    final targetMember = guildId != null
        ? interaction.resolveMember(guildId, targetId)
        : Future<Member?>.value();
    await Future.wait([guild, channel, targetMember]);

    return UserCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      user: user,
      member: await interaction.member,
      target: target,
      targetMember: await targetMember,
      guild: await guild,
      channel: await channel,
    );
  }
}
