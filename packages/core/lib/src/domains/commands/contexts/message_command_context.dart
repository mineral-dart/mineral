import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

final class MessageCommandContext extends CommandContext {
  /// The user who invoked the command.
  final User user;

  /// The invoking member, or `null` outside a guild.
  final Member? member;
  final Message target;
  final Guild? guild;

  MessageCommandContext({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.ctx,
    required this.user,
    required this.target,
    this.member,
    this.guild,
    super.channel,
    super.details,
  });

  static Future<MessageCommandContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final interaction = InteractionPayload(marshaller, datastore, payload);
    final user = await interaction.user;
    if (user == null) {
      throw StateError(
        'Cannot build MessageCommandContext: interaction has neither '
        '`user` nor `member.user`',
      );
    }

    final data = payload['data'] as Map<String, dynamic>;
    final targetId = data['target_id'] as String;
    final resolved = data['resolved'] as Map<String, dynamic>?;

    final messagesMap =
        resolved?['messages'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final messageJson = messagesMap[targetId] as Map<String, dynamic>?;

    if (messageJson == null) {
      throw StateError(
        'Cannot build MessageCommandContext: target message $targetId not '
        'present in interaction.data.resolved.messages',
      );
    }

    final guildId = payload['guild_id'] as String?;

    final enrichedMessageJson = {
      ...messageJson,
      if (guildId != null && messageJson['guild_id'] == null)
        'guild_id': guildId,
      if (messageJson['channel_id'] == null && payload['channel_id'] != null)
        'channel_id': payload['channel_id'],
    };

    final raw = await marshaller.serializers.message.normalize(
      enrichedMessageJson,
    );
    final target = await marshaller.serializers.message.serialize(raw);

    final channelId = payload['channel_id'] as String?;
    final guild = guildId != null
        ? datastore.guild.get(guildId, false)
        : Future<Guild?>.value();
    final channel = channelId != null
        ? datastore.channel.get(channelId, false)
        : Future<Channel?>.value();
    await Future.wait([guild, channel]);

    return MessageCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      details: InteractionDetails(payload),
      user: user,
      member: await interaction.member,
      target: target,
      guild: await guild,
      channel: await channel,
    );
  }
}
