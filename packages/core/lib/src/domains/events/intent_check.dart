import 'package:mineral/src/api/common/intent.dart';
import 'package:mineral/src/domains/events/event.dart';

/// Compares the intents sent to Discord with the events that have a handler.
final class IntentCheck {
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

  final int _intents;
  final Set<Event> _listened;

  /// [intents] is the bitfield sent to Discord, [listened] the events that
  /// have a handler.
  const IntentCheck({required int intents, required Set<Event> listened})
    : _intents = intents,
      _listened = listened;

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
      Event.ready => const [],
      Event.userUpdate => const [],
      Event.inviteCreate => const [Intent.guildInvites],
      Event.inviteDelete => const [Intent.guildInvites],
      Event.typing => const [
        Intent.guildMessageTyping,
        Intent.directMessageTyping,
      ],
      Event.guildAuditLog => const [Intent.guildModeration],
      Event.guildCreate => const [Intent.guilds],
      Event.guildUpdate => const [Intent.guilds],
      Event.guildDelete => const [Intent.guilds],
      Event.guildMessageCreate => const [Intent.guildMessages],
      Event.guildMessageUpdate => const [Intent.guildMessages],
      Event.guildMessageDelete => const [Intent.guildMessages],
      Event.guildMessageDeleteBulk => const [Intent.guildMessages],
      Event.guildChannelCreate => const [Intent.guilds],
      Event.guildChannelUpdate => const [Intent.guilds],
      Event.guildChannelDelete => const [Intent.guilds],
      Event.guildChannelPinsUpdate => const [Intent.guilds],
      Event.guildWebhooksUpdate => const [Intent.guildWebhooks],
      Event.privateChannelPinsUpdate => const [Intent.directMessages],
      Event.guildMemberAdd => const [Intent.guildMembers],
      Event.guildMemberRemove => const [Intent.guildMembers],
      Event.guildBanAdd => const [Intent.guildModeration],
      Event.guildBanRemove => const [Intent.guildModeration],
      Event.guildMemberUpdate => const [Intent.guildMembers],
      Event.guildPresenceUpdate => const [Intent.guildPresences],
      Event.guildEmojisUpdate => const [Intent.guildEmojisAndStickers],
      Event.guildStickersUpdate => const [Intent.guildEmojisAndStickers],
      Event.guildRoleCreate => const [Intent.guilds],
      Event.guildRoleUpdate => const [Intent.guilds],
      Event.guildRoleDelete => const [Intent.guilds],
      Event.guildButtonClick => const [],
      Event.guildModalSubmit => const [],
      Event.guildChannelSelect => const [],
      Event.guildRoleSelect => const [],
      Event.guildMemberSelect => const [],
      Event.guildMentionableSelect => const [],
      Event.guildTextSelect => const [],
      Event.guildThreadCreate => const [Intent.guilds],
      Event.guildThreadUpdate => const [Intent.guilds],
      Event.guildThreadDelete => const [Intent.guilds],
      Event.guildThreadMemberUpdate => const [Intent.guilds],
      Event.guildThreadMemberAdd => const [Intent.guilds, Intent.guildMembers],
      Event.guildThreadMemberRemove => const [
        Intent.guilds,
        Intent.guildMembers,
      ],
      Event.guildThreadListSync => const [Intent.guilds],
      Event.guildMemberChunk => const [],
      Event.guildMessageReactionAdd => const [Intent.guildMessageReactions],
      Event.guildMessageReactionRemove => const [Intent.guildMessageReactions],
      Event.guildMessageReactionRemoveAll => const [
        Intent.guildMessageReactions,
      ],
      Event.guildMessageReactionRemoveEmoji => const [
        Intent.guildMessageReactions,
      ],
      Event.guildPollVoteAdd => const [Intent.guildMessagePolls],
      Event.guildPollVoteRemove => const [Intent.guildMessagePolls],
      Event.guildRuleCreate => const [Intent.autoModerationConfiguration],
      Event.guildRuleUpdate => const [Intent.autoModerationConfiguration],
      Event.guildRuleDelete => const [Intent.autoModerationConfiguration],
      Event.guildRuleExecution => const [Intent.autoModerationExecution],
      Event.privateMessageCreate => const [Intent.directMessages],
      Event.privateMessageUpdate => const [Intent.directMessages],
      Event.privateMessageDelete => const [Intent.directMessages],
      Event.privateChannelCreate => const [],
      Event.privateChannelUpdate => const [],
      Event.privatePollVoteAdd => const [Intent.directMessagePolls],
      Event.privatePollVoteRemove => const [Intent.directMessagePolls],
      Event.privateChannelDelete => const [],
      Event.privateButtonClick => const [],
      Event.privateModalSubmit => const [],
      Event.privateUserSelect => const [],
      Event.privateMentionableSelect => const [],
      Event.privateTextSelect => const [],
      Event.privateMessageReactionAdd => const [Intent.directMessageReactions],
      Event.privateMessageReactionRemove => const [
        Intent.directMessageReactions,
      ],
      Event.privateMessageReactionRemoveAll => const [
        Intent.directMessageReactions,
      ],
      Event.privateMessageReactionRemoveEmoji => const [
        Intent.directMessageReactions,
      ],
      Event.voiceStateUpdate => const [Intent.guildVoiceStates],
      Event.voiceConnect => const [Intent.guildVoiceStates],
      Event.voiceDisconnect => const [Intent.guildVoiceStates],
      Event.voiceJoin => const [Intent.guildVoiceStates],
      Event.voiceLeave => const [Intent.guildVoiceStates],
      Event.voiceMove => const [Intent.guildVoiceStates],
      Event.guildApplicationCommandPermissionsUpdate => const [],
      Event.guildIntegrationsUpdate => const [Intent.guildIntegrations],
      Event.guildIntegrationCreate => const [Intent.guildIntegrations],
      Event.guildIntegrationUpdate => const [Intent.guildIntegrations],
      Event.guildIntegrationDelete => const [Intent.guildIntegrations],
      Event.guildVoiceChannelEffectSend => const [Intent.guildVoiceStates],
      Event.guildScheduledEventCreate => const [Intent.guildScheduledEvents],
      Event.guildScheduledEventUpdate => const [Intent.guildScheduledEvents],
      Event.guildScheduledEventDelete => const [Intent.guildScheduledEvents],
      Event.guildScheduledEventUserAdd => const [Intent.guildScheduledEvents],
      Event.guildScheduledEventUserRemove => const [
        Intent.guildScheduledEvents,
      ],
      Event.guildStageInstanceCreate => const [Intent.guilds],
      Event.guildStageInstanceUpdate => const [Intent.guilds],
      Event.guildStageInstanceDelete => const [Intent.guilds],
      Event.entitlementCreate => const [],
      Event.entitlementUpdate => const [],
      Event.entitlementDelete => const [],
      Event.subscriptionCreate => const [],
      Event.subscriptionUpdate => const [],
      Event.subscriptionDelete => const [],
      Event.guildSoundboardSoundCreate => const [Intent.guildEmojisAndStickers],
      Event.guildSoundboardSoundUpdate => const [Intent.guildEmojisAndStickers],
      Event.guildSoundboardSoundDelete => const [Intent.guildEmojisAndStickers],
      Event.guildSoundboardSoundsUpdate => const [
        Intent.guildEmojisAndStickers,
      ],
      Event.guildSoundboardSounds => const [],
      Event.voiceChannelStatusUpdate => const [],
      Event.voiceChannelStartTimeUpdate => const [],
      Event.guildChannelInfo => const [],
    };
  }
}
