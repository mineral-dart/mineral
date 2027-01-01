import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/services/datastore/parts.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';

abstract class CommandContext({
  required final Snowflake id,
  required final Snowflake applicationId,
  required final String token,
  required final int version,

  /// Entity context required to construct [Interaction]; subclasses pass
  /// their own [EntityContext] through `super.ctx`.
  @override required final EntityContext ctx,

  InteractionDetails? details,
}) with InteractionDetailsMixin, AnswerWaits {
  @override
  final InteractionDetails details = details ?? InteractionDetails(const {});

  /// The id of the guild, `null` in a direct message.
  Snowflake? get guildId => details.guildId;

  /// The id of the channel in which the command was invoked.
  Snowflake? get channelId => details.channelId;

  /// Reads the guild from the cache, then from Discord. `null` in a direct
  /// message.
  Future<Guild?> resolveServer({bool force = false}) async => switch (guildId) {
    final id? => await ctx.datastore.guild.getOrFail(id, force: force),
    null => null,
  };

  /// Reads the channel from the cache, then from Discord.
  Future<T?> resolveChannel<T extends Channel>({bool force = false}) async =>
      switch (channelId) {
        final id? => await ctx.datastore.channel.get<T>(id, force: force),
        null => null,
      };

  late final InteractionContract interaction = Interaction(
    token,
    id,
    datastore: ctx.datastore,
    runtimeState: ctx.runtimeState,
  );
}
