import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/user_client.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class User implements UserClient {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake id;
  final String username;
  final String discriminator;
  final String? avatar;
  final bool? bot;
  final bool? system;
  final bool? mfaEnabled;
  final String? locale;
  final bool? verified;
  final String? email;
  final int? flags;
  final PremiumTier? premiumType;
  final int? publicFlags;
  final UserAssets assets;
  final DateTime? createdAt;

  /// The guild whose server tag the user displays, if any.
  final PrimaryGuild? primaryGuild;
  Presence? presence;

  User({
    required EntityContext ctx,
    required this.id,
    required this.username,
    required this.discriminator,
    required this.avatar,
    required this.bot,
    required this.system,
    required this.mfaEnabled,
    required this.locale,
    required this.verified,
    required this.email,
    required this.flags,
    required this.premiumType,
    required this.publicFlags,
    required this.assets,
    required this.createdAt,
    required this.presence,
    this.primaryGuild,
  }) : _ctx = ctx;

  /// Resolve the user as [Member] from [Guild] id.
  /// ```dart
  /// final member = await user.toMember('240561194958716928');
  /// ```
  Future<Member?> toMember(String guildId) =>
      _datastore.member.get(guildId, id.value, false);

  /// Opens (or retrieves) the direct message channel with this user.
  /// ```dart
  /// final dm = await user.createDm();
  /// await dm.send(MessageBuilder.text('Hello'));
  /// ```
  Future<PrivateChannel> createDm() async {
    final channel = await _datastore.channel.createPrivateChannel(
      id.value,
      id.value,
    );

    return channel ?? (throw StateError('Unable to open a DM with $id.'));
  }

  @override
  String toString() => '<@$id>';
}
