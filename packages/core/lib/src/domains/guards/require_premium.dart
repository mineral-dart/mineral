import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/api/common/components/button.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';

/// Lets through the users, and the guilds, that have access to [skuId]. The
/// others get a button that opens the purchase of the SKU.
/// ```dart
/// command.addGuard(RequirePremium(premiumSkuId));
/// ```
final class RequirePremium implements Guard {
  final Snowflake skuId;
  final MessageBuilder Function(GuardedInteraction interaction)? _refusal;

  /// [refusal] builds the message shown to the others, by default a sentence in
  /// English and `Button.premium`.
  RequirePremium(
    this.skuId, {
    MessageBuilder Function(GuardedInteraction interaction)? refusal,
  }) : _refusal = refusal;

  @override
  MessageBuilder? check(GuardedInteraction interaction) {
    if (interaction.hasEntitlement(skuId)) {
      return null;
    }

    return _refusal?.call(interaction) ??
        (MessageBuilder.text('This is a premium feature.')
          ..addButton(Button.premium(skuId.value)));
  }
}
