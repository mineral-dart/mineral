import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/components/component_context.dart';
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
  late final InteractionContract interaction = Interaction(
    token,
    id,
    datastore: ctx.datastore,
    runtimeState: ctx.runtimeState,
  );
}
