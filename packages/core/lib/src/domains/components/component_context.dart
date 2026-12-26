import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/monetization/entitlement.dart';
import 'package:mineral/src/api/common/snowflake.dart';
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
}
