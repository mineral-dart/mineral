import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/components/component_context.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';

abstract class ComponentContextBase
    with InteractionDetailsMixin, AnswerWaits
    implements ComponentContext {
  @override
  final Snowflake id;

  @override
  final Snowflake applicationId;

  @override
  final String token;

  @override
  final int version;

  @override
  final String customId;

  /// Entity context required to construct [Interaction]; subclasses
  /// (button/select/modal contexts) pass their own [EntityContext.ctx]
  /// through `super.ctx`.
  @override
  final EntityContext ctx;

  @override
  final InteractionDetails details;

  @override
  late final InteractionContract interaction = Interaction(
    token,
    id,
    datastore: ctx.datastore,
    runtimeState: ctx.runtimeState,
  );

  ComponentContextBase({
    required this.id,
    required this.applicationId,
    required this.token,
    required this.version,
    required this.customId,
    required this.ctx,
    InteractionDetails? details,
  }) : details = details ?? InteractionDetails(const {});
}
