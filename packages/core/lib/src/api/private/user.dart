import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/user_client.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class User({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final String username,
  required final String discriminator,
  required final String? avatar,
  required final bool? bot,
  required final bool? system,
  required final bool? mfaEnabled,
  required final String? locale,
  required final bool? verified,
  required final String? email,
  required final int? flags,
  required final PremiumTier? premiumType,
  required final int? publicFlags,
  required final UserAssets assets,
  required var Presence? presence,

  /// The guild whose guild tag the user displays, if any.
  final PrimaryGuild? primaryGuild,
}) with EntityEquality implements UserClient {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    username,
    discriminator,
    avatar,
    bot,
    system,
    mfaEnabled,
    locale,
    verified,
    email,
    flags,
    premiumType,
    publicFlags,
    assets,
    primaryGuild,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  /// The moment the user created their Discord account.
  DateTime get createdAt => id.createdAt;

  /// Resolve the user as [Member] from [Guild] id.
  /// ```dart
  /// final member = await user.toMember('240561194958716928');
  /// ```
  Future<Member?> toMember(Object guildId) =>
      _datastore.member.get(guildId, id.value);

  /// Opens (or retrieves) the direct message channel with this user.
  /// ```dart
  /// final dm = await user.createDm();
  /// await dm.send(MessageBuilder.text('Hello'));
  /// ```
  Future<PrivateChannel> createDm() =>
      _datastore.channel.createPrivateChannel(id.value, id.value);

  @override
  String toString() => '<@$id>';
}
