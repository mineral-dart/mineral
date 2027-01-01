import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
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

  /// The channel in which the command was invoked, if available.
  final Channel? channel,
  InteractionDetails? details,
}) with InteractionDetailsMixin, AnswerWaits {
  @override
  final InteractionDetails details = details ?? InteractionDetails(const {});

  late final InteractionContract interaction = Interaction(
    token,
    id,
    datastore: ctx.datastore,
    runtimeState: ctx.runtimeState,
  );
}
