import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/monetization/entitlement.dart';
import 'package:mineral/src/api/common/snowflake.dart';

/// What Discord sends with every interaction, whatever its type.
final class InteractionDetails {
  final Map<String, dynamic> _json;

  InteractionDetails(this._json);

  late final Lang? locale = Lang.from(_json['locale'] as String?);

  late final Lang? guildLocale = Lang.from(_json['guild_locale'] as String?);

  late final List<Entitlement> entitlements = [
    for (final entitlement in _json['entitlements'] as List? ?? const [])
      Entitlement.fromJson(entitlement as Map<String, dynamic>),
  ];
}

mixin InteractionDetailsMixin {
  InteractionDetails get details;

  /// The language of the user's Discord client, or `null` when Mineral does not
  /// know it.
  ///
  /// ```dart
  /// final text = ctx.locale == Lang.fr ? 'Bonjour' : 'Hello';
  /// ```
  Lang? get locale => details.locale;

  /// The preferred language of the guild, `null` in a direct message.
  Lang? get guildLocale => details.guildLocale;

  /// What the user, or the guild, bought from the application.
  List<Entitlement> get entitlements => details.entitlements;

  /// Whether the user, or the guild, has access to [skuId] right now.
  ///
  /// ```dart
  /// if (!ctx.hasEntitlement(premiumSku)) {
  ///   // answer with Button.premium(premiumSku)
  /// }
  /// ```
  bool hasEntitlement(Snowflake skuId) => entitlements.any(
    (entitlement) => entitlement.skuId == skuId && entitlement.isActive,
  );
}
