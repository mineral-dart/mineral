import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/user_client.dart';
import 'package:mineral/src/api/guild/managers/member_voice_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

/// One minute short of the 28 days Discord accepts, so a clock slightly ahead
/// does not make the request fail.
const _longestExclusion = Duration(days: 27, hours: 23, minutes: 59);

final class Member implements UserClient {
  final EntityContext _ctx;

  DataStoreContract get _datastore => _ctx.datastore;
  WebsocketOrchestratorContract get _wss => _ctx.wss;

  final Snowflake id;
  final String username;
  final String? nickname;
  final String? globalName;
  final String? discriminator;
  final MemberAssets assets;
  final DateTime? premiumSince;
  final int? publicFlags;
  final MemberRoleManager roles;
  final bool isBot;
  final bool isPending;

  @Deprecated('Use isExcluded and excludedUntil instead.')
  final MemberTimeout timeout;
  final bool mfaEnabled;
  final String? locale;
  final PremiumTier premiumType;
  final DateTime? joinedAt;

  /// The permissions Discord sent with an interaction, in its channel.
  ///
  /// Everywhere else Discord does not send them, and this is empty even for an
  /// administrator: use [fetchPermissions] or [fetchPermissionsIn].
  final Permissions permissions;
  final int? accentColor;
  final MemberFlagsManager flags;
  final Snowflake guildId;

  /// Get related [Guild]
  /// ```dart
  /// final guild = await member.resolveServer();
  /// ```
  /// You can `force` the update by setting the `force` parameter to `true` to override [CacheProviderContract] by the Discord APi Response.
  /// ```dart
  /// final guild = await member.resolveServer(force: true);
  /// ```
  Future<Guild> resolveServer() => _datastore.guild.get(guildId.value, true);

  /// Get the [VoiceState] of the member inside [MemberVoiceManager].
  /// ```dart
  /// final voice = await member.resolveVoiceContext();
  /// ```
  ///
  /// You can `force` the update by setting the `force` parameter to `true` to override [CacheProviderContract] by the Discord APi Response.
  /// ```dart
  /// final voice = await member.resolveVoiceContext(force: true);
  /// ```
  Future<MemberVoiceManager> resolveVoiceContext({bool force = false}) async {
    final voiceState = await _datastore.member.getVoiceState(
      guildId.value,
      id.value,
      force,
    );
    return MemberVoiceManager(guildId, id, voiceState, ctx: _ctx);
  }

  /// Get the [Presence] of the member.
  /// ```dart
  /// final presence = await member.resolvePresence();
  /// ```
  Future<Presence> resolvePresence() =>
      _wss.getMemberPresence(guildId.value, id.value);

  /// Get the [User] behind this member.
  /// ```dart
  /// final user = await member.resolveUser();
  /// ```
  /// You can `force` the update by setting the `force` parameter to `true` to override [CacheProviderContract] by the Discord APi Response.
  /// ```dart
  /// final user = await member.resolveUser(force: true);
  /// ```
  Future<User> resolveUser({bool force = false}) async {
    final user = await _datastore.user.get(id.value, force);
    return user ?? (throw StateError('Unable to resolve the user $id.'));
  }

  /// Opens (or retrieves) the direct message channel with this member.
  /// ```dart
  /// final dm = await member.createDm();
  /// await dm.send(MessageBuilder.text('Hello'));
  /// ```
  Future<PrivateChannel> createDm() async {
    final channel = await _datastore.channel.createPrivateChannel(
      id.value,
      id.value,
    );

    return channel ?? (throw StateError('Unable to open a DM with $id.'));
  }

  DateTime get createdAt => id.createdAt;

  /// Whether the member is excluded right now.
  ///
  /// ```dart
  /// if (member.isExcluded) {
  ///   await member.unExclude();
  /// }
  /// ```
  bool get isExcluded => excludedUntil != null;

  /// The end of the current exclusion, or `null` when the member is not
  /// excluded.
  DateTime? get excludedUntil => timeout.isTimeout ? timeout.duration : null;

  /// Check if the member can bypass verification.
  ///
  /// ```dart
  /// if (member.canByPassVerification()) {
  ///  print('Member can bypass verification');
  /// }
  ///```
  bool get canByPassVerification =>
      flags.list.contains(MemberFlag.bypassedVerification);

  /// Check if the member has completed onboarding.
  ///
  /// ```dart
  /// if (member.hasCompletedOnboarding()) {
  ///   print('Member has completed onboarding');
  /// }
  ///```
  bool get hasCompletedOnboarding =>
      flags.list.contains(MemberFlag.completedOnboarding);

  /// Check if the member has started onboarding.
  ///
  /// ```dart
  /// if (member.hasStartedOnboarding()) {
  ///    print('Member has started onboarding');
  /// }
  ///```
  bool get hasStartedOnboarding =>
      flags.list.contains(MemberFlag.startedOnboarding);

  /// Check if the member has already rejoined the guild.
  ///
  /// ```dart
  /// if (member.hasRejoined()) {
  ///    print('Member has rejoined the guild');
  /// }
  ///```
  bool get hasRejoined => flags.list.contains(MemberFlag.didRejoin);

  /// Change the member's username.
  ///
  /// ```dart
  /// await member.setUsername('new-username', reason: 'Testing');
  /// ```
  Future<void> setUsername(String value, {String? reason}) =>
      _datastore.member.update(
        guildId: guildId.value,
        memberId: id.value,
        payload: {'username': value},
        reason: reason,
      );

  /// Whether this member is above [other] in the hierarchy of the guild: the
  /// owner first, then the member with the highest role.
  ///
  /// Discord refuses that a bot acts on a member above it, but it does not know
  /// who asked the bot: check it before a moderation command.
  ///
  /// ```dart
  /// if (!await moderator.isAbove(target)) {
  ///   await ctx.interaction.reply(
  ///     builder: MessageBuilder.text('You cannot do that.'),
  ///   );
  ///   return;
  /// }
  /// ```
  Future<bool> isAbove(Member other) async {
    if (id == other.id) {
      return false;
    }

    final guild = await _datastore.guild.get(guildId.value, false);
    return switch (guild.ownerId) {
      final owner when owner == id => true,
      final owner when owner == other.id => false,
      _ => roles.isAbove(other.roles),
    };
  }

  /// Fetch the permissions computed for this member in the guild.
  /// ```dart
  /// final permissions = await member.fetchPermissions();
  /// ```
  Future<Permissions> fetchPermissions() =>
      _datastore.member.fetchPermissions(guildId.value, id.value);

  /// Fetch the permissions computed for this member in a channel.
  /// ```dart
  /// final permissions = await member.fetchPermissionsIn('1091121140090535956');
  /// ```
  Future<Permissions> fetchPermissionsIn(Object channelId, {bool? implicit}) =>
      _datastore.member.fetchChannelPermissions(
        channelId,
        id.value,
        implicit: implicit,
      );

  /// Change the member's nickname.
  ///
  /// ```dart
  /// await member.setNickname('new-nickname', reason: 'Testing');
  /// ```
  Future<void> setNickname(String value, {String? reason}) =>
      _datastore.member.update(
        guildId: guildId.value,
        memberId: id.value,
        payload: {'nick': value},
        reason: reason,
      );

  /// Ban the member.
  ///
  /// ```dart
  /// await member.ban(deleteSince: Duration(days: 7), reason: 'Testing');
  /// ```
  Future<void> ban({Duration? deleteSince, String? reason}) =>
      _datastore.member.ban(
        guildId: guildId.value,
        memberId: id.value,
        deleteSince: deleteSince,
        reason: reason,
      );

  /// Kick the member.
  ///
  /// ```dart
  /// await member.kick(reason: 'Testing');
  /// ```
  Future<void> kick({String? reason}) => _datastore.member.kick(
    guildId: guildId.value,
    memberId: id.value,
    reason: reason,
  );

  /// Exclude the member. Without a [duration], the exclusion lasts 28 days, the
  /// longest Discord accepts.
  ///
  /// ```dart
  /// await member.exclude(duration: Duration(days: 7), reason: 'Testing');
  /// ```
  Future<void> exclude({Duration? duration, String? reason}) => edit(
    MemberBuilder(
      exclude: Exclusion.set(duration: duration ?? _longestExclusion),
    ),
    reason: reason,
  );

  /// Unexclude the member.
  ///
  /// ```dart
  /// await member.unExclude(reason: 'Testing');
  /// ```
  Future<void> unExclude({String? reason}) =>
      edit(MemberBuilder(exclude: Exclusion.remove), reason: reason);

  /// Enable the member's MFA. This member will be required to verify their account for accessing the guild.
  ///
  /// ```dart
  /// await member.enableMfa(reason: 'Testing');
  /// ```
  Future<void> enableMfa({String? reason}) => _datastore.member.update(
    guildId: guildId.value,
    memberId: id.value,
    payload: {'mfa_enable': true},
    reason: reason,
  );

  /// Disable the member's MFA.
  ///
  /// ```dart
  /// await member.disableMfa(reason: 'Testing');
  /// ```
  Future<void> disableMfa({String? reason}) => _datastore.member.update(
    guildId: guildId.value,
    memberId: id.value,
    payload: {'mfa_enable': false},
    reason: reason,
  );

  /// Toggle the member's MFA.
  ///
  /// ```dart
  /// await member.toggleMfa(reason: 'Testing');
  /// ```
  Future<void> toggleMfa({String? reason}) =>
      mfaEnabled ? disableMfa(reason: reason) : enableMfa(reason: reason);

  /// Edit the member. Only the values set on the builder are sent.
  ///
  /// ```dart
  /// await member.edit(
  ///   MemberBuilder(nickname: 'new-nickname', isMuted: true),
  ///   reason: 'Testing',
  /// );
  /// ```
  Future<void> edit(MemberBuilder builder, {String? reason}) =>
      _datastore.member.update(
        guildId: guildId.value,
        memberId: id.value,
        reason: reason,
        payload: {
          'nick': ?builder.nickname,
          'mute': ?builder.isMuted,
          'deaf': ?builder.isDeafened,
          if (builder.exclusion case final exclusion?)
            'communication_disabled_until': switch (exclusion) {
              ExclusionSet(:final duration) => toDiscordTimestamp(
                DateTime.now().add(duration),
              ),
              ExclusionRemove() => null,
            },
        },
      );

  Member({
    required EntityContext ctx,
    required this.id,
    required this.username,
    required this.nickname,
    required this.globalName,
    required this.discriminator,
    required this.assets,
    required this.flags,
    required this.premiumSince,
    required this.publicFlags,
    required this.roles,
    required this.isBot,
    required this.isPending,
    required this.timeout,
    required this.mfaEnabled,
    required this.locale,
    required this.premiumType,
    required this.joinedAt,
    required this.permissions,
    required this.accentColor,
    required this.guildId,
  }) : _ctx = ctx {
    flags.member = this;
  }

  @override
  String toString() => '<@$id>';
}
