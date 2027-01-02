import 'package:mineral/api.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';
import 'package:mineral/src/domains/services/datastore/parts.dart';

final class GuildButtonContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required super.channelId,
  required super.messageId,
  required super.ctx,

  /// The member who clicked the button.
  @override required final Member member,
  super.details,
}) extends ButtonContextBase {
  @override
  Snowflake get guildId => member.guildId;

  @override
  Future<Guild> resolveGuild({bool force = false}) =>
      ctx.datastore.guild.getOrFail(guildId, force: force);

  @override
  Future<GuildMessage?> resolveMessage({bool force = false}) => ctx
      .datastore
      .message
      .get<GuildMessage>(channelId, messageId, force: force, guildId: guildId);
}
