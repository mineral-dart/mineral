import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/monetization/entitlement.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/components/buttons/button_context.dart';
import 'package:mineral/src/domains/services/interactions/interaction_contract.dart';

abstract interface class ComponentContext {
  Snowflake get id;
  Snowflake get applicationId;
  String get token;
  int get version;
  String get customId;
  InteractionContract get interaction;

  /// The language of the user's Discord client.
  Lang? get locale;

  /// The preferred language of the guild, `null` in a direct message.
  Lang? get guildLocale;

  /// What the user, or the guild, bought from the application.
  List<Entitlement> get entitlements;

  /// Whether the user, or the guild, has access to [skuId] right now.
  bool hasEntitlement(Snowflake skuId);

  /// Waits for the next message of the user in this channel, or `null` after
  /// [timeout].
  ///
  /// See [AnswerWaits.waitForMessage].
  Future<BaseMessage?> waitForMessage({
    bool Function(BaseMessage message)? where,
    bool fromAnyone,
    Duration timeout,
  });

  /// Waits for the user to click on a button whose custom id matches
  /// [customId], or `null` after [timeout].
  ///
  /// See [AnswerWaits.waitForButton].
  Future<ButtonContext?> waitForButton(
    String customId, {
    bool fromAnyone,
    Duration timeout,
  });

  /// Waits for the user to choose in a select menu whose custom id matches
  /// [customId], or `null` after [timeout].
  ///
  /// See [AnswerWaits.waitForSelect].
  Future<SelectAnswer<T>?> waitForSelect<T extends Object>(
    String customId, {
    bool fromAnyone,
    Duration timeout,
  });
}
