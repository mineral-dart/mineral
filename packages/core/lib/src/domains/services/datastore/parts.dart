import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

abstract interface class DataStorePart;

abstract interface class ChannelPartContract implements DataStorePart {
  Future<Map<Snowflake, T>> fetch<T extends Channel>(
    Object guildId, {
    bool force = false,
  });

  Future<T?> get<T extends Channel>(Object id, {bool force = false});

  Future<T> create<T extends Channel>(
    Object? guildId,
    ChannelBuilderContract builder, {
    String? reason,
  });

  Future<PrivateChannel> createPrivateChannel(Object id, Object recipientId);

  Future<T> update<T extends Channel>(
    Object id,
    ChannelBuilderContract builder, {
    Object? guildId,
    String? reason,
  });

  Future<void> delete(Object id, {String? reason});

  /// Sets the status of a voice channel. A null [status] clears it.
  Future<void> setVoiceStatus(Object id, String? status, {String? reason});

  /// Creates or replaces the permission overwrite of a role or a member.
  Future<void> setPermissionOverwrite(
    Object id,
    ChannelPermissionOverwrite overwrite, {
    String? reason,
  });

  /// Removes the permission overwrite of the role or member [targetId].
  Future<void> removePermissionOverwrite(
    Object id,
    Object targetId, {
    String? reason,
  });
}

abstract interface class ThreadPartContract implements DataStorePart {
  Future<ThreadResult> fetchActives(Object guildId);

  Future<Map<Snowflake, PublicThreadChannel>> fetchPublicArchived(
    Object channelId,
  );

  Future<Map<Snowflake, PrivateThreadChannel>> fetchPrivateArchived(
    Object channelId,
  );

  Future<T> createWithoutMessage<T extends ThreadChannel>(
    Object? guildId,
    Object? channelId,
    ThreadChannelBuilder builder, {
    String? reason,
  });

  Future<T> createFromMessage<T extends ThreadChannel>(
    Object? guildId,
    Object? channelId,
    Object? messageId,
    ThreadChannelBuilder builder, {
    String? reason,
  });

  /// Adds a user to a thread.
  Future<void> addMember(Object threadId, Object userId);

  /// Removes a user from a thread.
  Future<void> removeMember(Object threadId, Object userId);
}

abstract interface class InteractionPartContract implements DataStorePart {
  Future<void> replyInteraction(
    Snowflake id,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  );

  /// Replaces the message the component is on.
  Future<void> updateMessage(
    Snowflake id,
    String token,
    MessageBuilder builder,
  );

  Future<void> editInteraction(
    Snowflake botId,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  );

  Future<void> deleteInteraction(Snowflake botId, String token);

  Future<void> noReplyInteraction(Snowflake id, String token, bool ephemeral);

  Future<Snowflake> createFollowup(
    Snowflake botId,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  );

  Future<void> editFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
    MessageBuilder builder,
    bool ephemeral,
  );

  Future<void> deleteFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
  );

  Future<void> waitInteraction(
    Snowflake id,
    String token, {
    bool ephemeral = true,
  });

  Future<void> sendModal(Snowflake id, String token, ModalBuilder modal);

  Future<void> sendAutocompleteResult(
    Snowflake id,
    String token,
    List<Choice> choices,
  );
}

abstract interface class MemberPartContract implements DataStorePart {
  Future<Map<Snowflake, Member>> fetch(Object guildId, {bool force = false});

  Future<Member?> get(Object guildId, Object id, {bool force = false});

  Future<Member> update({
    required Object guildId,
    required Object memberId,
    required Map<String, dynamic> payload,
    String? reason,
  });

  /// Fetches the permissions computed for [userId] in [guildId].
  Future<Permissions> fetchPermissions(Object guildId, Object userId);

  /// Fetches the permissions computed for [userId] in [channelId].
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object userId, {
    bool? implicit,
  });

  Future<void> ban({
    required Object guildId,
    required Duration? deleteSince,
    required Object memberId,
    String? reason,
  });

  Future<void> kick({
    required Object guildId,
    required Object memberId,
    String? reason,
  });

  Future<VoiceState?> getVoiceState(
    Object guildId,
    Object userId, {
    bool force = false,
  });

  /// Updates the current member of [guildId] (nickname, avatar, banner, bio).
  Future<Member> updateCurrent({
    required Object guildId,
    String? nickname,
    Image? avatar,
    Image? banner,
    String? bio,
    String? reason,
  });
}

abstract interface class BanPartContract implements DataStorePart {
  /// Fetch the bans of a guild, at most 1000 by request.
  Future<Map<Snowflake, GuildBan>> fetch(
    Object guildId, {
    int? limit,
    Object? before,
    Object? after,
  });

  Future<GuildBan?> get(Object guildId, Object userId);

  Future<void> remove(Object guildId, Object userId, {String? reason});

  /// Bans [userIds] with one request for 200 users.
  Future<BulkBanResult> addAll(
    Object guildId,
    Iterable<Object> userIds, {
    Duration? deleteSince,
    String? reason,
  });
}

/// Discord leaves the guild out of the messages it returns: pass `guildId` when
/// it is known, so that the message knows its guild.
abstract interface class MessagePartContract implements DataStorePart {
  Future<Map<Snowflake, T>> fetch<T extends BaseMessage>(
    Object channelId, {
    Object? around,
    Object? before,
    Object? after,
    int? limit,
    Object? guildId,
  });

  Future<T?> get<T extends BaseMessage>(
    Object channelId,
    Object id, {
    bool force = false,
    Object? guildId,
  });

  Future<PollAnswerVote> getPollVotes(
    Object? guildId,
    Object channelId,
    Object messageId,
    int answerId,
  );

  Future<T> update<T extends Message>({
    required Object id,
    required Object channelId,
    required MessageBuilder builder,
    Object? guildId,
  });

  /// Fetches one page of the pins of [channelId], newest pin first.
  Future<MessagePinPage<T>> fetchPins<T extends Message>(
    Object channelId, {
    DateTime? before,
    int? limit,
    Object? guildId,
  });

  Future<void> pin(Object channelId, Object id);

  Future<void> unpin(Object channelId, Object id);

  Future<void> crosspost(Object channelId, Object id);

  Future<void> delete(Object channelId, Object id, {String? reason});

  /// Deletes [ids], at most 100, none older than 14 days.
  Future<void> bulkDelete(Object channelId, List<Object> ids, {String? reason});

  /// Keeps only [attachments] on the message, with their new metadata.
  Future<T> updateAttachments<T extends Message>({
    required Object id,
    required Object channelId,
    required List<AttachmentUpdate> attachments,
    Object? guildId,
  });

  Future<T> send<T extends Message>(
    Object? guildId,
    Object channelId,
    MessageBuilder builder,
  );

  Future<T> sendPoll<T extends Message>(
    Object channelId,
    Poll poll, {
    Object? guildId,
  });

  Future<R> reply<T extends Channel, R extends Message>(
    Object id,
    Object channelId,
    MessageBuilder builder, {
    Object? guildId,
  });

  /// Forward a message to another channel.
  ///
  /// Posts a `message_reference` with `type: 1` (FORWARD) to [targetChannelId].
  /// [messageId] is the id of the message being forwarded.
  /// [sourceChannelId] is the channel the original message lives in.
  /// [guildId] is optional; include it for guild messages.
  Future<T> forward<T extends Message>(
    Object targetChannelId, {
    required Object messageId,
    required Object sourceChannelId,
    Object? guildId,
  });

  /// Searches the messages of [guildId] matching [query].
  Future<MessageSearchResult> search(Object guildId, MessageSearchQuery query);
}

abstract interface class RolePartContract implements DataStorePart {
  Future<Map<Snowflake, Role>> fetch(Object guildId, {bool force = false});

  Future<Role?> get(Object guildId, Object id, {bool force = false});

  /// Reads the roles [ids] of [guildId] from the cache, and asks Discord once
  /// for the roles of the guild when one is missing. An unknown id is absent.
  Future<Map<Snowflake, Role>> getMany(Object guildId, Iterable<Object> ids);

  /// Fetches the permissions of [roleId] combined with `@everyone` in [guildId].
  Future<Permissions> fetchPermissions(Object guildId, Object roleId);

  /// Fetches the permissions of [roleId] combined with `@everyone` in [channelId].
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object roleId, {
    bool? implicit,
  });

  Future<Role> create(
    Object guildId,
    String name,
    List<Permission> permissions,
    Color color,
    bool hoist,
    bool mentionable,
    String? reason, {
    RoleColors? colors,
  });

  Future<void> add({
    required Object memberId,
    required Object guildId,
    required Object roleId,
    required String? reason,
  });

  Future<void> remove({
    required Object memberId,
    required Object guildId,
    required Object roleId,
    required String? reason,
  });

  Future<void> sync({
    required Object memberId,
    required Object guildId,
    required List<Object> roleIds,
    required String? reason,
  });

  Future<Role> update({
    required Object id,
    required Object guildId,
    required Map<String, dynamic> payload,
    required String? reason,
  });

  Future<void> delete({
    required Object id,
    required Object guildId,
    required String? reason,
  });

  /// Fetches the number of members holding each role of [guildId].
  Future<Map<Snowflake, int>> fetchMemberCounts(Object guildId);
}

abstract interface class GuildPartContract implements DataStorePart {
  Future<Guild?> get(Object id, {bool force = false});

  Future<Guild> update(
    Object id,
    Map<String, dynamic> payload, {
    String? reason,
  });

  Future<void> delete(Object id, {String? reason});
}

extension GuildPartLookup on GuildPartContract {
  /// Like [GuildPartContract.get], but throws an [EntityNotFoundException]
  /// instead of returning `null`.
  Future<Guild> getOrFail(Object id, {bool force = false}) =>
      get(id, force: force).orNotFound('guild', id);
}

abstract interface class StickerPartContract implements DataStorePart {
  Future<Map<Snowflake, Sticker>> fetch(Object guildId, {bool force = false});

  Future<Sticker?> get(Object guildId, Object id, {bool force = false});

  Future<void> delete(Object guildId, Object stickerId);
}

abstract interface class UserPartContract implements DataStorePart {
  Future<User?> get(Object id, {bool force = false});
}

abstract interface class EmojiPartContract implements DataStorePart {
  Future<Map<Snowflake, Emoji>> fetch(Object guildId, {bool force = false});

  Future<Emoji?> get(Object guildId, Object id, {bool force = false});

  Future<Emoji> create(
    Object guildId,
    String name,
    Image image,
    List<Object> roles, {
    String? reason,
  });

  Future<Emoji> update({
    required Object id,
    required Object guildId,
    required Map<String, dynamic> payload,
    required String? reason,
  });

  Future<void> delete(Object guildId, Object emojiId, {String? reason});
}

abstract interface class RulesPartContract implements DataStorePart {
  Future<Map<Snowflake, AutoModerationRule>> fetch(
    Object guildId, {
    bool force = false,
  });

  Future<AutoModerationRule?> get(
    Object guildId,
    Object id, {
    bool force = false,
  });

  Future<AutoModerationRule> create({
    required Object guildId,
    required String name,
    required AutoModerationEventType eventType,
    required TriggerType triggerType,
    required List<Action> actions,
    TriggerMetadata? triggerMetadata,
    List<Snowflake> exemptRoles = const [],
    List<Snowflake> exemptChannels = const [],
    bool enabled = true,
    String? reason,
  });

  Future<AutoModerationRule> update({
    required Object id,
    required Object guildId,
    required Map<String, dynamic> payload,
    required String? reason,
  });

  Future<void> delete(Object guildId, Object ruleId, {String? reason});
}

abstract interface class ReactionPartContract implements DataStorePart {
  Future<Map<Snowflake, User>> getUsersForEmoji(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  );

  Future<void> add(Object channelId, Object messageId, PartialEmoji emoji);

  Future<void> remove(Object channelId, Object messageId, PartialEmoji emoji);

  Future<void> removeAll(Object channelId, Object messageId);

  Future<void> removeForEmoji(
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  );

  Future<void> removeForUser(
    Object userId,
    Object channelId,
    Object messageId,
    PartialEmoji emoji,
  );
}

abstract interface class WebhookPartContract implements DataStorePart {
  Future<Map<Snowflake, Webhook>> fetchForChannel(Object channelId);

  Future<Map<Snowflake, Webhook>> fetchForServer(Object guildId);

  Future<Webhook?> get(Object id, {bool force = false});

  Future<Webhook?> getWithToken(Object id, String token);

  Future<Webhook> create({
    required Object channelId,
    required String name,
    String? avatar,
    String? reason,
  });

  Future<Webhook> update({
    required Object id,
    String? name,
    String? avatar,
    Object? channelId,
    String? reason,
  });

  Future<Webhook> updateWithToken({
    required Object id,
    required String token,
    String? name,
    String? avatar,
  });

  Future<void> delete({required Object id, String? reason});

  Future<void> deleteWithToken({required Object id, required String token});

  Future<Message?> execute({
    required Object id,
    required String token,
    required MessageBuilder builder,
    Object? threadId,
    bool wait,
  });

  Future<Message?> getMessage({
    required Object id,
    required String token,
    required Object messageId,
    Object? threadId,
  });

  Future<Message?> editMessage({
    required Object id,
    required String token,
    required Object messageId,
    required MessageBuilder builder,
    Object? threadId,
  });

  Future<void> deleteMessage({
    required Object id,
    required String token,
    required Object messageId,
    Object? threadId,
  });

  Future<void> executeGithub({
    required Object id,
    required String token,
    required Map<String, dynamic> payload,
    Object? threadId,
  });

  Future<void> executeSlack({
    required Object id,
    required String token,
    required Map<String, dynamic> payload,
    Object? threadId,
  });
}

abstract interface class GuildScheduledEventPartContract
    implements DataStorePart {
  Future<Map<Snowflake, GuildScheduledEvent>> fetchForServer(
    Object guildId, {
    bool? withUserCount,
  });

  Future<GuildScheduledEvent?> get(
    Object guildId,
    Object id, {
    bool force = false,
    bool? withUserCount,
  });

  Future<GuildScheduledEvent> create({
    required Object guildId,
    required String name,
    required GuildScheduledEventPrivacyLevel privacyLevel,
    required DateTime scheduledStartTime,
    required GuildScheduledEventEntityType entityType,
    Object? channelId,
    GuildScheduledEventEntityMetadata? entityMetadata,
    DateTime? scheduledEndTime,
    String? description,
    String? image,
    String? reason,
  });

  Future<GuildScheduledEvent> update({
    required Object guildId,
    required Object id,
    Object? channelId,
    GuildScheduledEventEntityMetadata? entityMetadata,
    String? name,
    GuildScheduledEventPrivacyLevel? privacyLevel,
    DateTime? scheduledStartTime,
    DateTime? scheduledEndTime,
    String? description,
    GuildScheduledEventEntityType? entityType,
    GuildScheduledEventStatus? status,
    String? image,
    String? reason,
  });

  Future<void> delete({
    required Object guildId,
    required Object id,
    String? reason,
  });

  Future<List<GuildScheduledEventUser>> fetchUsers({
    required Object guildId,
    required Object id,
    int? limit,
    bool? withMember,
    Object? before,
    Object? after,
  });
}

abstract interface class InvitePartContract implements DataStorePart {
  Future<Invite?> get(String code, {bool force = false});

  Future<InviteMetadata?> getExtrasMetadata(String code, {bool force = false});

  Future<Invite> create({
    required Object channelId,
    Duration? maxAge,
    int? maxUses,
    bool? temporary,
    bool? unique,
    InviteTargetType? targetType,
    Object? targetUserId,
    Object? targetApplicationId,
    List<Object>? roleIds,
    List<Object>? targetUserIds,
    String? reason,
  });

  Future<void> delete(String code, {String? reason});

  /// Lists the users allowed to accept the invite.
  Future<List<Snowflake>> fetchTargetUsers(String code);

  /// Replaces the users allowed to accept the invite with [userIds].
  Future<void> updateTargetUsers(String code, List<Object> userIds);

  /// Allows [userId] to accept the invite.
  Future<void> addTargetUser(String code, Object userId);

  /// Stops [userId] from accepting the invite.
  Future<void> removeTargetUser(String code, Object userId);

  /// Allows every user of [userIds] to accept the invite, 1000 at most.
  Future<void> bulkAddTargetUsers(String code, List<Object> userIds);

  /// Stops every user of [userIds] from accepting the invite, 1000 at most.
  Future<void> bulkRemoveTargetUsers(String code, List<Object> userIds);

  /// Reads the progress of the job processing the target users CSV.
  Future<InviteTargetUsersJobStatus> fetchTargetUsersJobStatus(String code);
}

abstract interface class ApplicationEmojiPartContract implements DataStorePart {
  Future<Map<Snowflake, Emoji>> fetch(Object applicationId);

  Future<Emoji?> get(Object applicationId, Object emojiId);

  Future<Emoji> create(Object applicationId, String name, Image image);

  Future<Emoji> update(Object applicationId, Object emojiId, String name);

  Future<void> delete(Object applicationId, Object emojiId);
}

abstract interface class WelcomeScreenPartContract implements DataStorePart {
  Future<WelcomeScreen> fetch(Object guildId);

  Future<WelcomeScreen> update(
    Object guildId, {
    bool? enabled,
    List<Map<String, dynamic>>? welcomeChannels,
    String? description,
    String? reason,
  });
}

abstract interface class OnboardingPartContract implements DataStorePart {
  Future<Onboarding> fetch(Object guildId);

  Future<Onboarding> update(
    Object guildId, {
    List<OnboardingPrompt>? prompts,
    List<Object>? defaultChannelIds,
    bool? enabled,
    OnboardingMode? mode,
    String? reason,
  });
}

abstract interface class TemplatePartContract implements DataStorePart {
  Future<Map<String, GuildTemplate>> fetchForServer(Object guildId);

  Future<GuildTemplate?> getByCode(String code);

  Future<GuildTemplate> create(
    Object guildId, {
    required String name,
    String? description,
  });

  Future<GuildTemplate> sync(Object guildId, String code);

  Future<GuildTemplate> update(
    Object guildId,
    String code, {
    String? name,
    String? description,
  });

  Future<GuildTemplate> delete(Object guildId, String code);
}

abstract interface class StageInstancePartContract implements DataStorePart {
  Future<StageInstance?> get(Object channelId);

  Future<StageInstance> create({
    required Object channelId,
    required String topic,
    StagePrivacyLevel? privacyLevel,
    bool? sendStartNotification,
    Object? guildScheduledEventId,
    String? reason,
  });

  Future<StageInstance> update({
    required Object channelId,
    String? topic,
    StagePrivacyLevel? privacyLevel,
    String? reason,
  });

  Future<void> delete({required Object channelId, String? reason});
}

abstract interface class SoundboardPartContract implements DataStorePart {
  Future<List<SoundboardSound>> fetchDefault();

  Future<Map<Snowflake, SoundboardSound>> fetchForServer(Object guildId);

  Future<SoundboardSound?> get(Object guildId, Object soundId);

  Future<SoundboardSound> create(
    Object guildId, {
    required String name,
    required String sound,
    double? volume,
    Object? emojiId,
    String? emojiName,
    String? reason,
  });

  Future<SoundboardSound> update(
    Object guildId,
    Object soundId, {
    String? name,
    double? volume,
    Object? emojiId,
    String? emojiName,
    String? reason,
  });

  Future<void> delete(Object guildId, Object soundId, {String? reason});

  /// Sends a soundboard sound to a voice channel.
  ///
  /// The bot must already be connected to the voice channel, otherwise
  /// Discord rejects the request. Mineral core does not join voice channels
  /// (it never sends gateway opcode 4); voice connections belong to the
  /// future `mineral_voice` package.
  Future<void> sendToChannel(
    Object channelId, {
    required Object soundId,
    Object? sourceGuildId,
  });
}

abstract interface class MonetizationPartContract implements DataStorePart {
  Future<List<Sku>> fetchSkus(Object applicationId);

  Future<List<Entitlement>> fetchEntitlements(
    Object applicationId, {
    Object? userId,
    List<Object>? skuIds,
    Object? guildId,
    bool? excludeEnded,
    int? limit,
    Object? before,
    Object? after,
  });

  Future<Entitlement> createTestEntitlement(
    Object applicationId, {
    required Object skuId,
    required Object ownerId,
    required EntitlementOwnerType ownerType,
  });

  Future<void> consumeEntitlement(Object applicationId, Object entitlementId);

  Future<void> deleteTestEntitlement(
    Object applicationId,
    Object entitlementId,
  );

  Future<List<Subscription>> fetchSubscriptions(
    Object skuId, {
    Object? userId,
    int? limit,
    Object? before,
    Object? after,
  });

  Future<Subscription?> getSubscription(Object skuId, Object subscriptionId);
}
