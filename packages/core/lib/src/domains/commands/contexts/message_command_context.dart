import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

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
  });

  static Future<MessageCommandContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload,
  ) async {
    final memberMap = payload['member'] as Map<String, dynamic>?;
    final invokerMap =
        payload['user'] as Map<String, dynamic>? ??
        memberMap?['user'] as Map<String, dynamic>?;
    if (invokerMap == null) {
      throw StateError(
        'Cannot build MessageCommandContext: interaction has neither '
        '`user` nor `member.user`',
      );
    }
    final invokerId = invokerMap['id'] as String;
    final user = await datastore.user.get(invokerId, false);
    if (user == null) {
      throw StateError(
        'Cannot build MessageCommandContext: user $invokerId not found in cache',
      );
    }
    final invokerGuildId = payload['guild_id'] as String?;
    final member = invokerGuildId != null
        ? await datastore.member.get(invokerGuildId, invokerId, false)
        : null;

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
    Guild? guild;
    if (guildId != null) {
      guild = await datastore.guild.get(guildId, false);
    }

    final channelId = payload['channel_id'] as String?;

    return MessageCommandContext(
      ctx: ctx,
      id: Snowflake.parse(payload['id']),
      applicationId: Snowflake.parse(payload['application_id']),
      token: payload['token'] as String,
      version: payload['version'] as int,
      user: user,
      member: member,
      target: target,
      guild: guild,
      channel: channelId != null
          ? await datastore.channel.get(channelId, false)
          : null,
    );
  }
}
