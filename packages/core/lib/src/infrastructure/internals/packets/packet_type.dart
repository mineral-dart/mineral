import 'package:mineral/contracts.dart';

enum PacketType implements PacketTypeContract {
  ready('READY'),
  resumed('RESUMED'),

  interactionCreate('INTERACTION_CREATE'),

  messageCreate('MESSAGE_CREATE'),
  messageUpdate('MESSAGE_UPDATE'),
  messageDelete('MESSAGE_DELETE'),
  messageDeleteBulk('MESSAGE_DELETE_BULK'),
  messageReactionAdd('MESSAGE_REACTION_ADD'),
  messageReactionRemove('MESSAGE_REACTION_REMOVE'),
  messageReactionRemoveAll('MESSAGE_REACTION_REMOVE_ALL'),
  messageReactionRemoveEmoji('MESSAGE_REACTION_REMOVE_EMOJI'),

  threadCreate('THREAD_CREATE'),
  threadUpdate('THREAD_UPDATE'),
  threadDelete('THREAD_DELETE'),
  threadListSync('THREAD_LIST_SYNC'),
  threadMemberUpdate('THREAD_MEMBER_UPDATE'),
  threadMembersUpdate('THREAD_MEMBERS_UPDATE'),

  guildCreate('GUILD_CREATE'),
  guildUpdate('GUILD_UPDATE'),
  guildDelete('GUILD_DELETE'),

  channelCreate('CHANNEL_CREATE'),
  channelUpdate('CHANNEL_UPDATE'),
  channelDelete('CHANNEL_DELETE'),

  guildMemberAdd('GUILD_MEMBER_ADD'),
  guildMemberRemove('GUILD_MEMBER_REMOVE'),
  guildMemberUpdate('GUILD_MEMBER_UPDATE'),
  guildMemberChunk('GUILD_MEMBERS_CHUNK'),

  guildBanAdd('GUILD_BAN_ADD'),
  guildBanRemove('GUILD_BAN_REMOVE'),

  guildAuditLogEntryCreate('GUILD_AUDIT_LOG_ENTRY_CREATE'),

  presenceUpdate('PRESENCE_UPDATE'),

  guildRoleCreate('GUILD_ROLE_CREATE'),
  guildRoleUpdate('GUILD_ROLE_UPDATE'),
  guildRoleDelete('GUILD_ROLE_DELETE'),

  guildEmojisUpdate('GUILD_EMOJIS_UPDATE'),
  guildStickersUpdate('GUILD_STICKERS_UPDATE'),

  autoModerationRuleCreate('AUTO_MODERATION_RULE_CREATE'),
  autoModerationRuleUpdate('AUTO_MODERATION_RULE_UPDATE'),
  autoModerationRuleDelete('AUTO_MODERATION_RULE_DELETE'),
  autoModerationActionExecution('AUTO_MODERATION_ACTION_EXECUTION'),

  channelPinsUpdate('CHANNEL_PINS_UPDATE'),

  voiceStateUpdate('VOICE_STATE_UPDATE'),
  voiceChannelStatusUpdate('VOICE_CHANNEL_STATUS_UPDATE'),
  voiceChannelEffectSend('VOICE_CHANNEL_EFFECT_SEND'),

  userUpdate('USER_UPDATE'),

  inviteCreate('INVITE_CREATE'),
  inviteDelete('INVITE_DELETE'),

  messagePollVoteAdd('MESSAGE_POLL_VOTE_ADD'),
  messagePollVoteRemove('MESSAGE_POLL_VOTE_REMOVE'),

  typingStart('TYPING_START'),

  webhooksUpdate('WEBHOOKS_UPDATE'),

  applicationCommandPermissionsUpdate('APPLICATION_COMMAND_PERMISSIONS_UPDATE'),

  guildIntegrationsUpdate('GUILD_INTEGRATIONS_UPDATE'),
  integrationCreate('INTEGRATION_CREATE'),
  integrationUpdate('INTEGRATION_UPDATE'),
  integrationDelete('INTEGRATION_DELETE'),

  guildScheduledEventCreate('GUILD_SCHEDULED_EVENT_CREATE'),
  guildScheduledEventUpdate('GUILD_SCHEDULED_EVENT_UPDATE'),
  guildScheduledEventDelete('GUILD_SCHEDULED_EVENT_DELETE'),
  guildScheduledEventUserAdd('GUILD_SCHEDULED_EVENT_USER_ADD'),
  guildScheduledEventUserRemove('GUILD_SCHEDULED_EVENT_USER_REMOVE'),

  stageInstanceCreate('STAGE_INSTANCE_CREATE'),
  stageInstanceUpdate('STAGE_INSTANCE_UPDATE'),
  stageInstanceDelete('STAGE_INSTANCE_DELETE'),

  entitlementCreate('ENTITLEMENT_CREATE'),
  entitlementUpdate('ENTITLEMENT_UPDATE'),
  entitlementDelete('ENTITLEMENT_DELETE'),

  subscriptionCreate('SUBSCRIPTION_CREATE'),
  subscriptionUpdate('SUBSCRIPTION_UPDATE'),
  subscriptionDelete('SUBSCRIPTION_DELETE'),

  guildSoundboardSoundCreate('GUILD_SOUNDBOARD_SOUND_CREATE'),
  guildSoundboardSoundUpdate('GUILD_SOUNDBOARD_SOUND_UPDATE'),
  guildSoundboardSoundDelete('GUILD_SOUNDBOARD_SOUND_DELETE'),
  guildSoundboardSoundsUpdate('GUILD_SOUNDBOARD_SOUNDS_UPDATE'),
  soundboardSounds('SOUNDBOARD_SOUNDS'),

  voiceChannelStartTimeUpdate('VOICE_CHANNEL_START_TIME_UPDATE'),
  channelInfo('CHANNEL_INFO');

  @override
  final String name;

  const PacketType(this.name);
}
