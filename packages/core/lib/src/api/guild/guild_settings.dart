import 'package:mineral/api.dart';

final class GuildSettings({
  required final String? bitfieldPermission,
  required final int? afkTimeout,
  required final bool hasWidgetEnabled,
  required final VerificationLevel verificationLevel,
  required final DefaultMessageNotification defaultMessageNotifications,
  required final ExplicitContentFilter explicitContentFilter,
  required final List<String> features,
  required final MfaLevel mfaLevel,
  required final List<SystemChannelFlag> systemChannelFlags,
  required final String? vanityUrlCode,
  required final GuildSubscription subscription,
  required final String preferredLocale,
  required final int? maxVideoChannelUsers,
  required final NsfwLevel nsfwLevel,
  required final RulesManager rulesManager,
}) with ValueEquality {
  @override
  List<Object?> get values => [
    bitfieldPermission,
    afkTimeout,
    hasWidgetEnabled,
    verificationLevel,
    defaultMessageNotifications,
    explicitContentFilter,
    features.toSet(),
    mfaLevel,
    systemChannelFlags.toSet(),
    vanityUrlCode,
    subscription,
    preferredLocale,
    maxVideoChannelUsers,
    nsfwLevel,
  ];
}
