import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class Guild({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final String name,
  required final Snowflake ownerId,
  required final MemberManager members,
  required final GuildSettings settings,
  required final RoleManager roles,
  required final ChannelManager channels,
  required final String? description,
  required final String? applicationId,
  required final GuildAsset assets,
  required final GuildThreadManager threads,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    name,
    ownerId,
    settings,
    description,
    applicationId,
    assets,
    channels.afkChannelId,
    channels.systemChannelId,
    channels.rulesChannelId,
    channels.publicUpdatesChannelId,
    channels.safetyAlertsChannelId,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  DateTime get createdAt => id.createdAt;

  /// The bans of this guild.
  ///
  /// ```dart
  /// await guild.bans.remove(userId, reason: 'Appeal accepted');
  /// ```
  BanManager get bans => BanManager(id, ctx: _ctx);

  /// Access this guild's guild templates.
  TemplateManager get templates => TemplateManager(id, ctx: _ctx);

  /// Access this guild's scheduled events.
  ScheduledEventManager get scheduledEvents =>
      ScheduledEventManager(id, ctx: _ctx);

  /// Access this guild's soundboard sounds.
  SoundboardManager get soundboardSounds => SoundboardManager(id, ctx: _ctx);

  /// Set the guild's name.
  ///
  /// ```dart
  /// await guild.setName('New Guild Name', reason: 'Testing');
  /// ```
  Future<Guild> setName(String name, {String? reason}) async {
    return _datastore.guild.update(id.value, {'name': name}, reason: reason);
  }

  /// Set the guild's description.
  ///
  /// ```dart
  /// await guild.setDescription('New Guild Description', reason: 'Testing');
  /// ```
  Future<Guild> setDescription(String description, {String? reason}) async {
    return _datastore.guild.update(id.value, {
      'description': description,
    }, reason: reason);
  }

  /// Set the default message notifications for the guild.
  ///
  /// ```dart
  /// await guild.setDefaultMessageNotifications(DefaultMessageNotification.allMessages, reason: 'Testing');
  /// ```
  Future<Guild> setDefaultMessageNotifications(
    DefaultMessageNotification value, {
    String? reason,
  }) async {
    return _datastore.guild.update(id.value, {
      'default_message_notifications': value.value,
    }, reason: reason);
  }

  /// Set the explicit content filter for the guild.
  ///
  /// ```dart
  /// await guild.setExplicitContentFilter(ExplicitContentFilter.disabled, reason: 'Testing');
  /// ```
  Future<Guild> setExplicitContentFilter(
    ExplicitContentFilter value, {
    String? reason,
  }) async {
    return _datastore.guild.update(id.value, {
      'explicit_content_filter': value.value,
    }, reason: reason);
  }

  /// Set the guild's afk timeout.
  ///
  ///  ```dart
  ///  await guild.setAfkTimeout(300, reason: 'Testing');
  ///  ```
  Future<Guild> setAfkTimeout(int value, {String? reason}) async {
    return _datastore.guild.update(id.value, {
      'afk_timeout': value,
    }, reason: reason);
  }

  /// Set the guild's enabled premium features.
  ///
  /// ```dart
  /// await guild.enablePremiumProgressBar(true, reason: 'Testing');
  /// ```
  Future<Guild> enablePremiumProgressBar(bool value, {String? reason}) async {
    return _datastore.guild.update(id.value, {
      'premium_progress_bar_enabled': value,
    }, reason: reason);
  }

  /// Set the guild's safety alerts channel.
  ///
  /// ```dart
  /// await guild.setSafetyAlertsChannel('1091121140090535956', reason: 'Testing');
  /// ```
  Future<Guild> setSafetyAlertsChannel(
    Object? channelId, {
    String? reason,
  }) async {
    return _datastore.guild.update(id.value, {
      'safety_alerts_channel_id': Snowflake.nullable(channelId),
    }, reason: reason);
  }

  /// Set the guild's preferred locale.
  ///
  /// ```dart
  /// await guild.setPreferredLocale('en-US', reason: 'Testing');
  /// ```
  Future<Guild> setPreferredLocale(String value, {String? reason}) async {
    return _datastore.guild.update(id.value, {
      'preferred_locale': value,
    }, reason: reason);
  }

  /// Set the guild's vanity url code.
  ///
  /// ```dart
  /// await guild.setVanityUrlCode('new-vanity-url', reason: 'Testing');
  /// ```
  Future<Guild> setVanityUrlCode(String value, {String? reason}) async {
    return _datastore.guild.update(id.value, {
      'vanity_url_code': value,
    }, reason: reason);
  }

  /// Resolve the guild owner's name.
  /// ```dart
  /// final owner = await guild.resolveOwner();
  /// ```
  Future<Member> resolveOwner({bool force = false}) async {
    return _datastore.member
        .get(id.value, ownerId.value, force: force)
        .orNotFound('member', ownerId);
  }

  /// Asks Discord for the ephemeral channel data (voice status and start
  /// time) of this guild. The answer arrives as a channel info event.
  void requestChannelInfo() => _ctx.wss.requestChannelInfo(id.value);

  /// Fetch the guild welcome screen.
  ///
  /// ```dart
  /// final screen = await guild.fetchWelcomeScreen();
  /// ```
  Future<WelcomeScreen> fetchWelcomeScreen() =>
      _datastore.welcomeScreen.fetch(id.value);

  /// Update the guild welcome screen.
  ///
  /// Only the provided parameters are sent in the request body.
  ///
  /// ```dart
  /// await guild.updateWelcomeScreen(
  ///   description: 'Welcome!',
  ///   enabled: true,
  ///   reason: 'Setting up welcome screen',
  /// );
  /// ```
  Future<WelcomeScreen> updateWelcomeScreen({
    bool? enabled,
    List<WelcomeChannel>? welcomeChannels,
    String? description,
    String? reason,
  }) {
    final channelsJson = welcomeChannels?.map((c) => c.toJson()).toList();
    return _datastore.welcomeScreen.update(
      id.value,
      enabled: enabled,
      welcomeChannels: channelsJson,
      description: description,
      reason: reason,
    );
  }

  /// Fetch the guild onboarding configuration.
  ///
  /// ```dart
  /// final onboarding = await guild.fetchOnboarding();
  /// ```
  Future<Onboarding> fetchOnboarding() => _datastore.onboarding.fetch(id.value);

  /// Update the guild onboarding configuration.
  ///
  /// Only the provided parameters are sent in the request body.
  ///
  /// ```dart
  /// await guild.updateOnboarding(
  ///   enabled: true,
  ///   mode: OnboardingMode.default_,
  ///   reason: 'Enabling onboarding',
  /// );
  /// ```
  Future<Onboarding> updateOnboarding({
    List<OnboardingPrompt>? prompts,
    List<Object>? defaultChannelIds,
    bool? enabled,
    OnboardingMode? mode,
    String? reason,
  }) {
    return _datastore.onboarding.update(
      id.value,
      prompts: prompts,
      defaultChannelIds: defaultChannelIds,
      enabled: enabled,
      mode: mode,
      reason: reason,
    );
  }

  /// Searches the messages of this guild matching [query].
  ///
  /// Throws when Discord has not indexed the guild yet; retry after a delay.
  Future<MessageSearchResult> searchMessages(MessageSearchQuery query) =>
      _datastore.message.search(id.value, query);
}
