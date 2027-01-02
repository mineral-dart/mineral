import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/domains/components/component_context_base.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

/// Answers [reply] with the first refusal of [guards], if there is one.
/// Returns whether every guard let the interaction through.
Future<bool> runGuards(
  List<Guard> guards,
  GuardedInteraction interaction,
  InteractionContract reply,
) async {
  final refusal = await refusalOf(guards, interaction);
  if (refusal == null) {
    return true;
  }
  await reply.reply(builder: refusal, ephemeral: true);
  return false;
}

Future<bool> runComponentGuards(
  List<Guard> guards,
  ComponentContextBase context,
) => runGuards(
  guards,
  GuardedInteraction(context.customId, context.details),
  context.interaction,
);

Future<MessageBuilder?> refusalOf(
  List<Guard> guards,
  GuardedInteraction interaction,
) async {
  for (final guard in guards) {
    final refusal = await guard.check(interaction);
    if (refusal != null) {
      return refusal;
    }
  }
  return null;
}
