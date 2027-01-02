import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/events/contracts/guild_events.dart';
import 'package:mineral/src/domains/events/contracts/voice_status_events.dart';
import 'package:mineral/src/domains/events/event_bucket.dart';

final class GuildBucket(final EventBucket _events) {
  void guildCreate(FutureOr<void> Function(Guild guild) handle) =>
      _events.make(.guildCreate, (GuildCreateArgs p) => handle(p.guild));

  void guildUpdate(
    FutureOr<void> Function(Guild? before, Guild after) handle,
  ) => _events.make(
    .guildUpdate,
    (GuildUpdateArgs p) => handle(p.before, p.after),
  );

  void guildDelete(FutureOr<void> Function(Guild? guild) handle) =>
      _events.make(.guildDelete, (GuildDeleteArgs p) => handle(p.guild));

  void messageCreate(FutureOr<void> Function(GuildMessage message) handle) =>
      _events.make(
        .guildMessageCreate,
        (GuildMessageCreateArgs p) => handle(p.message),
      );

  void messageUpdate(
    FutureOr<void> Function(GuildMessage? before, GuildMessage after) handle,
  ) => _events.make(
    .guildMessageUpdate,
    (GuildMessageUpdateArgs p) => handle(p.before, p.after),
  );

  void messageDelete(
    FutureOr<void> Function(
      Guild guild,
      GuildChannel channel,
      Snowflake messageId,
      Message? message,
    )
    handle,
  ) => _events.make(
    .guildMessageDelete,
    (GuildMessageDeleteArgs p) =>
        handle(p.guild, p.channel, p.messageId, p.message),
  );

  void messageDeleteBulk(
    FutureOr<void> Function(
      Guild guild,
      GuildChannel channel,
      List<Snowflake> messageIds,
      Map<Snowflake, Message> messages,
    )
    handle,
  ) => _events.make(
    .guildMessageDeleteBulk,
    (GuildMessageDeleteBulkArgs p) =>
        handle(p.guild, p.channel, p.messageIds, p.messages),
  );

  void channelCreate(FutureOr<void> Function(GuildChannel channel) handle) =>
      _events.make(
        .guildChannelCreate,
        (GuildChannelCreateArgs p) => handle(p.channel),
      );

  void channelUpdate(
    FutureOr<void> Function(GuildChannel? before, GuildChannel after) handle,
  ) => _events.make(
    .guildChannelUpdate,
    (GuildChannelUpdateArgs p) => handle(p.before, p.after),
  );

  void channelDelete(FutureOr<void> Function(GuildChannel? channel) handle) =>
      _events.make(
        .guildChannelDelete,
        (GuildChannelDeleteArgs p) => handle(p.channel),
      );

  void channelPinsUpdate(
    FutureOr<void> Function(Guild guild, GuildChannel channel) handle,
  ) => _events.make(
    .guildChannelPinsUpdate,
    (GuildChannelPinsUpdateArgs p) => handle(p.guild, p.channel),
  );

  void webhooksUpdate(
    FutureOr<void> Function(Guild guild, GuildChannel? channel) handle,
  ) => _events.make(
    .guildWebhooksUpdate,
    (GuildWebhooksUpdateArgs p) => handle(p.guild, p.channel),
  );

  void memberAdd(FutureOr<void> Function(Guild guild, Member member) handle) =>
      _events.make(
        .guildMemberAdd,
        (GuildMemberAddArgs p) => handle(p.guild, p.member),
      );

  void memberRemove(FutureOr<void> Function(Guild guild, User? user) handle) =>
      _events.make(
        .guildMemberRemove,
        (GuildMemberRemoveArgs p) => handle(p.guild, p.user),
      );

  void memberUpdate(
    FutureOr<void> Function(Guild guild, Member? before, Member after) handle,
  ) => _events.make(
    .guildMemberUpdate,
    (GuildMemberUpdateArgs p) => handle(p.guild, p.before, p.after),
  );

  void memberChunk(
    FutureOr<void> Function(Guild guild, List<Member> members) handle,
  ) => _events.make(
    .guildMemberChunk,
    (GuildMemberChunkArgs p) => handle(p.guild, p.members),
  );

  void roleCreate(FutureOr<void> Function(Guild guild, Role role) handle) =>
      _events.make(
        .guildRoleCreate,
        (GuildRoleCreateArgs p) => handle(p.guild, p.role),
      );

  void roleUpdate(
    FutureOr<void> Function(Guild guild, Role? before, Role after) handle,
  ) => _events.make(
    .guildRoleUpdate,
    (GuildRoleUpdateArgs p) => handle(p.guild, p.before, p.after),
  );

  void roleDelete(FutureOr<void> Function(Guild guild, Role? role) handle) =>
      _events.make(
        .guildRoleDelete,
        (GuildRoleDeleteArgs p) => handle(p.guild, p.role),
      );

  void presenceUpdate(
    FutureOr<void> Function(Member member, Presence presence) handle,
  ) => _events.make(
    .guildPresenceUpdate,
    (GuildPresenceUpdateArgs p) => handle(p.member, p.presence),
  );

  void banAdd(FutureOr<void> Function(Guild guild, User user) handle) => _events
      .make(.guildBanAdd, (GuildBanAddArgs p) => handle(p.guild, p.user));

  void banRemove(FutureOr<void> Function(Guild guild, User user) handle) =>
      _events.make(
        .guildBanRemove,
        (GuildBanRemoveArgs p) => handle(p.guild, p.user),
      );

  void emojisUpdate(
    FutureOr<void> Function(Guild guild, Map<Snowflake, Emoji> emojis) handle,
  ) => _events.make(
    .guildEmojisUpdate,
    (GuildEmojisUpdateArgs p) => handle(p.guild, p.emojis),
  );

  void stickersUpdate(
    FutureOr<void> Function(Guild guild, Map<Snowflake, Sticker> stickers)
    handle,
  ) => _events.make(
    .guildStickersUpdate,
    (GuildStickersUpdateArgs p) => handle(p.guild, p.stickers),
  );

  void buttonClick(
    FutureOr<void> Function(GuildButtonContext ctx) handle, {
    String? customId,
  }) => _events.make(
    .guildButtonClick,
    (GuildButtonClickArgs p) => handle(p.ctx),
    customId: customId,
  );

  void modalSubmit(
    FutureOr<void> Function(GuildModalContext ctx, ModalValues data) handle, {
    String? customId,
  }) => _events.make(
    .guildModalSubmit,
    (GuildModalSubmitArgs p) => handle(p.ctx, p.data),
    customId: customId,
  );

  void channelSelect(
    FutureOr<void> Function(GuildSelectContext ctx, List<GuildChannel> channels)
    handle, {
    String? customId,
  }) => _events.make(
    .guildChannelSelect,
    (GuildChannelSelectArgs p) => handle(p.ctx, p.channels),
    customId: customId,
  );

  void roleSelect(
    FutureOr<void> Function(GuildSelectContext ctx, List<Role> roles) handle, {
    String? customId,
  }) => _events.make(
    .guildRoleSelect,
    (GuildRoleSelectArgs p) => handle(p.ctx, p.roles),
    customId: customId,
  );

  void memberSelect(
    FutureOr<void> Function(GuildSelectContext ctx, List<Member> members)
    handle, {
    String? customId,
  }) => _events.make(
    .guildMemberSelect,
    (GuildMemberSelectArgs p) => handle(p.ctx, p.members),
    customId: customId,
  );

  void textSelect(
    FutureOr<void> Function(GuildSelectContext ctx, List<String> values)
    handle, {
    String? customId,
  }) => _events.make(
    .guildTextSelect,
    (GuildTextSelectArgs p) => handle(p.ctx, p.values),
    customId: customId,
  );

  void mentionableSelect(
    FutureOr<void> Function(GuildSelectContext ctx, List<Object> mentionables)
    handle, {
    String? customId,
  }) => _events.make(
    .guildMentionableSelect,
    (GuildMentionableSelectArgs p) => handle(p.ctx, p.mentionables),
    customId: customId,
  );

  void threadCreate(
    FutureOr<void> Function(Guild guild, ThreadChannel thread) handle,
  ) => _events.make(
    .guildThreadCreate,
    (GuildThreadCreateArgs p) => handle(p.guild, p.thread),
  );

  void threadUpdate(
    FutureOr<void> Function(
      Guild guild,
      ThreadChannel? before,
      ThreadChannel after,
    )
    handle,
  ) => _events.make(
    .guildThreadUpdate,
    (GuildThreadUpdateArgs p) => handle(p.guild, p.before, p.after),
  );

  void threadDelete(
    FutureOr<void> Function(Guild guild, ThreadChannel? thread) handle,
  ) => _events.make(
    .guildThreadDelete,
    (GuildThreadDeleteArgs p) => handle(p.guild, p.thread),
  );

  void threadListSync(
    FutureOr<void> Function(Guild guild, List<ThreadChannel> threads) handle,
  ) => _events.make(
    .guildThreadListSync,
    (GuildThreadListSyncArgs p) => handle(p.guild, p.threads),
  );

  void threadMemberUpdate(
    FutureOr<void> Function(Guild guild, ThreadChannel thread, Member member)
    handle,
  ) => _events.make(
    .guildThreadMemberUpdate,
    (GuildThreadMemberArgs p) => handle(p.guild, p.thread, p.member),
  );

  void threadMemberAdd(
    FutureOr<void> Function(Guild guild, ThreadChannel thread, Member member)
    handle,
  ) => _events.make(
    .guildThreadMemberAdd,
    (GuildThreadMemberArgs p) => handle(p.guild, p.thread, p.member),
  );

  void threadMemberRemove(
    FutureOr<void> Function(Guild guild, ThreadChannel thread, Member member)
    handle,
  ) => _events.make(
    .guildThreadMemberRemove,
    (GuildThreadMemberArgs p) => handle(p.guild, p.thread, p.member),
  );

  void messageReactionAdd(
    FutureOr<void> Function(MessageReaction reaction) handle,
  ) => _events.make(
    .guildMessageReactionAdd,
    (GuildMessageReactionAddArgs p) => handle(p.reaction),
  );

  void messageReactionRemove(
    FutureOr<void> Function(MessageReaction reaction) handle,
  ) => _events.make(
    .guildMessageReactionRemove,
    (GuildMessageReactionRemoveArgs p) => handle(p.reaction),
  );

  void messageReactionRemoveAll(
    FutureOr<void> Function(
      Guild guild,
      GuildTextChannel channel,
      Message message,
    )
    handle,
  ) => _events.make(
    .guildMessageReactionRemoveAll,
    (GuildMessageReactionRemoveAllArgs p) =>
        handle(p.guild, p.channel, p.message),
  );

  void messageReactionRemoveEmoji(
    FutureOr<void> Function(
      Guild guild,
      GuildTextChannel channel,
      Message message,
      PartialEmoji emoji,
    )
    handle,
  ) => _events.make(
    .guildMessageReactionRemoveEmoji,
    (GuildMessageReactionRemoveEmojiArgs p) =>
        handle(p.guild, p.channel, p.message, p.emoji),
  );

  void auditLog(FutureOr<void> Function(AuditLog audit) handle) =>
      _events.make(.guildAuditLog, (GuildAuditLogArgs p) => handle(p.audit));

  void pollVoteAdd(
    FutureOr<void> Function(PollAnswerVote<Message> answer, User user) handle,
  ) => _events.make(
    .guildPollVoteAdd,
    (GuildPollVoteAddArgs p) => handle(p.answer, p.user),
  );

  void pollVoteRemove(
    FutureOr<void> Function(PollAnswerVote<Message> answer, User user) handle,
  ) => _events.make(
    .guildPollVoteRemove,
    (GuildPollVoteRemoveArgs p) => handle(p.answer, p.user),
  );

  void ruleCreate(FutureOr<void> Function(AutoModerationRule rule) handle) =>
      _events.make(.guildRuleCreate, (GuildRuleCreateArgs p) => handle(p.rule));

  void ruleUpdate(
    FutureOr<void> Function(
      AutoModerationRule? before,
      AutoModerationRule after,
    )
    handle,
  ) => _events.make(
    .guildRuleUpdate,
    (GuildRuleUpdateArgs p) => handle(p.before, p.after),
  );

  void ruleDelete(FutureOr<void> Function(AutoModerationRule rule) handle) =>
      _events.make(.guildRuleDelete, (GuildRuleDeleteArgs p) => handle(p.rule));

  void ruleExecution(FutureOr<void> Function(RuleExecution execution) handle) =>
      _events.make(
        .guildRuleExecution,
        (GuildRuleExecutionArgs p) => handle(p.execution),
      );

  void integrationsUpdate(FutureOr<void> Function(Guild guild) handle) =>
      _events.make(
        .guildIntegrationsUpdate,
        (GuildIntegrationsUpdateArgs p) => handle(p.guild),
      );

  void integrationCreate(
    FutureOr<void> Function(Guild guild, Integration integration) handle,
  ) => _events.make(
    .guildIntegrationCreate,
    (GuildIntegrationCreateArgs p) => handle(p.guild, p.integration),
  );

  void integrationUpdate(
    FutureOr<void> Function(Guild guild, Integration integration) handle,
  ) => _events.make(
    .guildIntegrationUpdate,
    (GuildIntegrationUpdateArgs p) => handle(p.guild, p.integration),
  );

  void integrationDelete(
    FutureOr<void> Function(
      Guild guild,
      Snowflake integrationId,
      Snowflake? applicationId,
    )
    handle,
  ) => _events.make(
    .guildIntegrationDelete,
    (GuildIntegrationDeleteArgs p) =>
        handle(p.guild, p.integrationId, p.applicationId),
  );

  void applicationCommandPermissionsUpdate(
    FutureOr<void> Function(
      Guild guild,
      GuildApplicationCommandPermissions permissions,
    )
    handle,
  ) => _events.make(
    .guildApplicationCommandPermissionsUpdate,
    (GuildApplicationCommandPermissionsUpdateArgs p) =>
        handle(p.guild, p.permissions),
  );

  void scheduledEventCreate(
    FutureOr<void> Function(Guild guild, GuildScheduledEvent event) handle,
  ) => _events.make(
    .guildScheduledEventCreate,
    (GuildScheduledEventCreateArgs p) => handle(p.guild, p.event),
  );

  void scheduledEventUpdate(
    FutureOr<void> Function(
      Guild guild,
      GuildScheduledEvent? before,
      GuildScheduledEvent after,
    )
    handle,
  ) => _events.make(
    .guildScheduledEventUpdate,
    (GuildScheduledEventUpdateArgs p) => handle(p.guild, p.before, p.after),
  );

  void scheduledEventDelete(
    FutureOr<void> Function(Guild guild, GuildScheduledEvent event) handle,
  ) => _events.make(
    .guildScheduledEventDelete,
    (GuildScheduledEventDeleteArgs p) => handle(p.guild, p.event),
  );

  void scheduledEventUserAdd(
    FutureOr<void> Function(Guild guild, Snowflake eventId, User user) handle,
  ) => _events.make(
    .guildScheduledEventUserAdd,
    (GuildScheduledEventUserAddArgs p) => handle(p.guild, p.eventId, p.user),
  );

  void scheduledEventUserRemove(
    FutureOr<void> Function(Guild guild, Snowflake eventId, User user) handle,
  ) => _events.make(
    .guildScheduledEventUserRemove,
    (GuildScheduledEventUserRemoveArgs p) => handle(p.guild, p.eventId, p.user),
  );

  void voiceChannelEffectSend(
    FutureOr<void> Function(
      Guild guild,
      GuildChannel channel,
      Member member,
      PartialEmoji? emoji,
      VoiceChannelEffectAnimationType? animationType,
      int? animationId,
      Snowflake? soundId,
      double? soundVolume,
    )
    handle,
  ) => _events.make(
    .guildVoiceChannelEffectSend,
    (GuildVoiceChannelEffectSendArgs p) => handle(
      p.guild,
      p.channel,
      p.member,
      p.emoji,
      p.animationType,
      p.animationId,
      p.soundId,
      p.soundVolume,
    ),
  );

  void stageInstanceCreate(
    FutureOr<void> Function(Guild guild, StageInstance instance) handle,
  ) => _events.make(
    .guildStageInstanceCreate,
    (GuildStageInstanceCreateArgs p) => handle(p.guild, p.instance),
  );

  void stageInstanceUpdate(
    FutureOr<void> Function(Guild guild, StageInstance instance) handle,
  ) => _events.make(
    .guildStageInstanceUpdate,
    (GuildStageInstanceUpdateArgs p) => handle(p.guild, p.instance),
  );

  void stageInstanceDelete(
    FutureOr<void> Function(Guild guild, StageInstance instance) handle,
  ) => _events.make(
    .guildStageInstanceDelete,
    (GuildStageInstanceDeleteArgs p) => handle(p.guild, p.instance),
  );

  void soundboardSoundCreate(
    FutureOr<void> Function(Guild guild, SoundboardSound sound) handle,
  ) => _events.make(
    .guildSoundboardSoundCreate,
    (GuildSoundboardSoundCreateArgs p) => handle(p.guild, p.sound),
  );

  void soundboardSoundUpdate(
    FutureOr<void> Function(Guild guild, SoundboardSound sound) handle,
  ) => _events.make(
    .guildSoundboardSoundUpdate,
    (GuildSoundboardSoundUpdateArgs p) => handle(p.guild, p.sound),
  );

  void soundboardSoundDelete(
    FutureOr<void> Function(Guild guild, Snowflake soundId) handle,
  ) => _events.make(
    .guildSoundboardSoundDelete,
    (GuildSoundboardSoundDeleteArgs p) => handle(p.guild, p.soundId),
  );

  void soundboardSoundsUpdate(
    FutureOr<void> Function(Guild guild, List<SoundboardSound> sounds) handle,
  ) => _events.make(
    .guildSoundboardSoundsUpdate,
    (GuildSoundboardSoundsUpdateArgs p) => handle(p.guild, p.sounds),
  );

  void soundboardSounds(
    FutureOr<void> Function(Guild guild, List<SoundboardSound> sounds) handle,
  ) => _events.make(
    .guildSoundboardSounds,
    (GuildSoundboardSoundsArgs p) => handle(p.guild, p.sounds),
  );

  void voiceChannelStatusUpdate(
    FutureOr<void> Function(
      Guild guild,
      GuildVoiceChannel channel,
      String? status,
    )
    handle,
  ) => _events.make(
    .voiceChannelStatusUpdate,
    (VoiceChannelStatusUpdateArgs p) => handle(p.guild, p.channel, p.status),
  );

  void voiceChannelStartTimeUpdate(
    FutureOr<void> Function(
      Guild guild,
      GuildVoiceChannel channel,
      DateTime? startTime,
    )
    handle,
  ) => _events.make(
    .voiceChannelStartTimeUpdate,
    (VoiceChannelStartTimeUpdateArgs p) =>
        handle(p.guild, p.channel, p.startTime),
  );

  void channelInfo(
    FutureOr<void> Function(Guild guild, List<ChannelInfo> channels) handle,
  ) => _events.make(
    .guildChannelInfo,
    (GuildChannelInfoArgs p) => handle(p.guild, p.channels),
  );
}
