import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/components/component_context.dart';
import 'package:mineral/src/domains/services/datastore/parts.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';

abstract class ComponentContextBase({
  @override required final Snowflake id,
  @override required final Snowflake applicationId,
  @override required final String token,
  @override required final int version,
  @override required final String customId,

  /// Entity context required to construct [Interaction]; subclasses
  /// (button/select/modal contexts) pass their own [EntityContext.ctx]
  /// through `super.ctx`.
  @override required final EntityContext ctx,
  InteractionDetails? details,
}) with InteractionDetailsMixin, AnswerWaits implements ComponentContext {
  @override
  final InteractionDetails details = details ?? InteractionDetails(const {});

  @override
  Snowflake get userId => details.userId;

  @override
  Snowflake? get guildId => details.guildId;

  @override
  Snowflake? get channelId => details.channelId;

  @override
  Member? get member => null;

  @override
  User? get user => null;

  @override
  Future<Guild?> resolveGuild({bool force = false}) async => switch (guildId) {
    final id? => await ctx.datastore.guild.getOrFail(id, force: force),
    null => null,
  };

  @override
  Future<T?> resolveChannel<T extends Channel>({bool force = false}) async =>
      switch (channelId) {
        final id? => await ctx.datastore.channel.get<T>(id, force: force),
        null => null,
      };

  @override
  late final InteractionContract interaction = Interaction(
    token,
    id,
    datastore: ctx.datastore,
    runtimeState: ctx.runtimeState,
  );
}
