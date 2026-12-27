import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/monetization/entitlement.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';

/// What Discord sends with every interaction, whatever its type.
final class InteractionDetails {
  final Map<String, dynamic> _json;

  InteractionDetails(this._json);

  late final Lang? locale = Lang.from(_json['locale'] as String?);

  late final Lang? guildLocale = Lang.from(_json['guild_locale'] as String?);

  Map<String, dynamic>? get _member => _json['member'] as Map<String, dynamic>?;

  late final Snowflake userId = Snowflake.parse(
    ((_member?['user'] ?? _json['user']) as Map<String, dynamic>)['id'],
  );

  late final Snowflake? guildId = Snowflake.nullable(
    _json['guild_id'] ?? (_json['guild'] as Map<String, dynamic>?)?['id'],
  );

  late final Snowflake? channelId = Snowflake.nullable(_json['channel_id']);

  /// The permissions of the member in the channel, overwrites included.
  late final Permissions? permissions = switch (_member?['permissions']) {
    final String raw => Permissions.fromInt(int.parse(raw)),
    _ => null,
  };

  late final List<Snowflake> roleIds = [
    for (final id in _member?['roles'] as List? ?? const [])
      Snowflake.parse(id),
  ];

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
