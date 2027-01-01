import 'package:mineral/src/api/common/intent.dart';
import 'package:mineral/src/domains/events/event.dart';

/// Compares the intents sent to Discord with the events that have a handler.
final class const IntentCheck({
  required final int _intents,
  required final Set<Event> _listened,
}) {
  static const _names = <int, String>{
    Intent.guilds: 'guilds',
    Intent.guildMembers: 'guildMembers',
    Intent.guildModeration: 'guildModeration',
    Intent.guildEmojisAndStickers: 'guildEmojisAndStickers',
    Intent.guildIntegrations: 'guildIntegrations',
    Intent.guildWebhooks: 'guildWebhooks',
    Intent.guildInvites: 'guildInvites',
    Intent.guildVoiceStates: 'guildVoiceStates',
    Intent.guildPresences: 'guildPresences',
    Intent.guildMessages: 'guildMessages',
    Intent.guildMessageReactions: 'guildMessageReactions',
    Intent.guildMessageTyping: 'guildMessageTyping',
    Intent.directMessages: 'directMessages',
    Intent.directMessageReactions: 'directMessageReactions',
    Intent.directMessageTyping: 'directMessageTyping',
    Intent.messageContent: 'messageContent',
    Intent.guildScheduledEvents: 'guildScheduledEvents',
    Intent.autoModerationConfiguration: 'autoModerationConfiguration',
    Intent.autoModerationExecution: 'autoModerationExecution',
    Intent.guildMessagePolls: 'guildMessagePolls',
    Intent.directMessagePolls: 'directMessagePolls',
  };

  /// [intents] is the bitfield sent to Discord, [listened] the events that
  /// have a handler.
  this;

  /// One message per listened event that Discord will never send.
  List<String> get missing {
    final messages = <String>[];

    for (final event in Event.values) {
      if (!_listened.contains(event)) {
        continue;
      }

      final needed = _intentsOf(event);
      if (needed.isEmpty || needed.any((intent) => _intents & intent != 0)) {
        continue;
      }

      final alternatives = needed
          .map((intent) => 'Intent.${_names[intent]}')
          .join(' or ');
      messages.add(
        '${event.name} will never be called: it needs $alternatives, '
        'which is not in INTENT.',
      );
    }

    return messages;
  }

  /// One message per privileged intent that no listened event needs.
  List<String> get unused {
    final messages = <String>[];

    if (_isUnused(Intent.guildMembers, _membersEvents)) {
      messages.add(
        'Intent.guildMembers is privileged and no handler needs it. '
        'Remove it if you do not request or read the member list.',
      );
    }

    if (_isUnused(Intent.guildPresences, _presenceEvents)) {
      messages.add(
        'Intent.guildPresences is privileged and no handler needs it. '
        'Remove it if you do not read presences.',
      );
    }

    if (_isUnused(Intent.messageContent, _contentEvents)) {
      messages.add(
        'Intent.messageContent is privileged and no handler needs it. '
        'Remove it if you do not read the content of messages.',
      );
    }

    return messages;
  }

  static const _membersEvents = {
    Event.guildMemberAdd,
    Event.guildMemberRemove,
    Event.guildMemberUpdate,
    Event.guildMemberChunk,
    Event.guildThreadMemberAdd,
    Event.guildThreadMemberRemove,
  };

  static const _presenceEvents = {Event.guildPresenceUpdate};

  static const _contentEvents = {
    Event.guildMessageCreate,
    Event.guildMessageUpdate,
    Event.privateMessageCreate,
    Event.privateMessageUpdate,
  };

  bool _isUnused(int intent, Set<Event> users) {
    return _intents & intent != 0 && !_listened.any(users.contains);
  }

  static List<int> _intentsOf(Event event) {
    return switch (event) {
      .ready => const [],
      .userUpdate => const [],
      .inviteCreate => const [Intent.guildInvites],
      .inviteDelete => const [Intent.guildInvites],
      .typing => const [Intent.guildMessageTyping, Intent.directMessageTyping],
      .guildAuditLog => const [Intent.guildModeration],
      .guildCreate => const [Intent.guilds],
      .guildUpdate => const [Intent.guilds],
      .guildDelete => const [Intent.guilds],
      .guildMessageCreate => const [Intent.guildMessages],
      .guildMessageUpdate => const [Intent.guildMessages],
      .guildMessageDelete => const [Intent.guildMessages],
      .guildMessageDeleteBulk => const [Intent.guildMessages],
      .guildChannelCreate => const [Intent.guilds],
      .guildChannelUpdate => const [Intent.guilds],
      .guildChannelDelete => const [Intent.guilds],
      .guildChannelPinsUpdate => const [Intent.guilds],
      .guildWebhooksUpdate => const [Intent.guildWebhooks],
      .privateChannelPinsUpdate => const [Intent.directMessages],
      .guildMemberAdd => const [Intent.guildMembers],
      .guildMemberRemove => const [Intent.guildMembers],
      .guildBanAdd => const [Intent.guildModeration],
      .guildBanRemove => const [Intent.guildModeration],
      .guildMemberUpdate => const [Intent.guildMembers],
      .guildPresenceUpdate => const [Intent.guildPresences],
      .guildEmojisUpdate => const [Intent.guildEmojisAndStickers],
      .guildStickersUpdate => const [Intent.guildEmojisAndStickers],
      .guildRoleCreate => const [Intent.guilds],
      .guildRoleUpdate => const [Intent.guilds],
      .guildRoleDelete => const [Intent.guilds],
      .guildButtonClick => const [],
      .guildModalSubmit => const [],
      .guildChannelSelect => const [],
      .guildRoleSelect => const [],
      .guildMemberSelect => const [],
      .guildMentionableSelect => const [],
      .guildTextSelect => const [],
      .guildThreadCreate => const [Intent.guilds],
      .guildThreadUpdate => const [Intent.guilds],
      .guildThreadDelete => const [Intent.guilds],
      .guildThreadMemberUpdate => const [Intent.guilds],
      .guildThreadMemberAdd => const [Intent.guilds, Intent.guildMembers],
      .guildThreadMemberRemove => const [Intent.guilds, Intent.guildMembers],
      .guildThreadListSync => const [Intent.guilds],
      .guildMemberChunk => const [],
      .guildMessageReactionAdd => const [Intent.guildMessageReactions],
      .guildMessageReactionRemove => const [Intent.guildMessageReactions],
      .guildMessageReactionRemoveAll => const [Intent.guildMessageReactions],
      .guildMessageReactionRemoveEmoji => const [Intent.guildMessageReactions],
      .guildPollVoteAdd => const [Intent.guildMessagePolls],
      .guildPollVoteRemove => const [Intent.guildMessagePolls],
      .guildRuleCreate => const [Intent.autoModerationConfiguration],
      .guildRuleUpdate => const [Intent.autoModerationConfiguration],
      .guildRuleDelete => const [Intent.autoModerationConfiguration],
      .guildRuleExecution => const [Intent.autoModerationExecution],
      .privateMessageCreate => const [Intent.directMessages],
      .privateMessageUpdate => const [Intent.directMessages],
      .privateMessageDelete => const [Intent.directMessages],
      .privateChannelCreate => const [],
      .privateChannelUpdate => const [],
      .privatePollVoteAdd => const [Intent.directMessagePolls],
      .privatePollVoteRemove => const [Intent.directMessagePolls],
      .privateChannelDelete => const [],
      .privateButtonClick => const [],
      .privateModalSubmit => const [],
      .privateUserSelect => const [],
      .privateMentionableSelect => const [],
      .privateTextSelect => const [],
      .privateMessageReactionAdd => const [Intent.directMessageReactions],
      .privateMessageReactionRemove => const [Intent.directMessageReactions],
      .privateMessageReactionRemoveAll => const [Intent.directMessageReactions],
      .privateMessageReactionRemoveEmoji => const [
        Intent.directMessageReactions,
      ],
      .voiceStateUpdate => const [Intent.guildVoiceStates],
      .voiceConnect => const [Intent.guildVoiceStates],
      .voiceDisconnect => const [Intent.guildVoiceStates],
      .voiceJoin => const [Intent.guildVoiceStates],
      .voiceLeave => const [Intent.guildVoiceStates],
      .voiceMove => const [Intent.guildVoiceStates],
      .guildApplicationCommandPermissionsUpdate => const [],
      .guildIntegrationsUpdate => const [Intent.guildIntegrations],
      .guildIntegrationCreate => const [Intent.guildIntegrations],
      .guildIntegrationUpdate => const [Intent.guildIntegrations],
      .guildIntegrationDelete => const [Intent.guildIntegrations],
      .guildVoiceChannelEffectSend => const [Intent.guildVoiceStates],
      .guildScheduledEventCreate => const [Intent.guildScheduledEvents],
      .guildScheduledEventUpdate => const [Intent.guildScheduledEvents],
      .guildScheduledEventDelete => const [Intent.guildScheduledEvents],
      .guildScheduledEventUserAdd => const [Intent.guildScheduledEvents],
      .guildScheduledEventUserRemove => const [Intent.guildScheduledEvents],
      .guildStageInstanceCreate => const [Intent.guilds],
      .guildStageInstanceUpdate => const [Intent.guilds],
      .guildStageInstanceDelete => const [Intent.guilds],
      .entitlementCreate => const [],
      .entitlementUpdate => const [],
      .entitlementDelete => const [],
      .subscriptionCreate => const [],
      .subscriptionUpdate => const [],
      .subscriptionDelete => const [],
      .guildSoundboardSoundCreate => const [Intent.guildEmojisAndStickers],
      .guildSoundboardSoundUpdate => const [Intent.guildEmojisAndStickers],
      .guildSoundboardSoundDelete => const [Intent.guildEmojisAndStickers],
      .guildSoundboardSoundsUpdate => const [Intent.guildEmojisAndStickers],
      .guildSoundboardSounds => const [],
      .voiceChannelStatusUpdate => const [],
      .voiceChannelStartTimeUpdate => const [],
      .guildChannelInfo => const [],
    };
  }
}
