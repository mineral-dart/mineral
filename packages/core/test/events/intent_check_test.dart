import 'package:mineral/src/api/common/intent.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/intent_check.dart';
import 'package:test/test.dart';

void main() {
  group('missing', () {
    test('reports an event whose intent is absent', () {
      final check = IntentCheck(
        intents: Intent.guilds,
        listened: {Event.guildMemberAdd},
      );

      expect(check.missing, [
        'guildMemberAdd will never be called: it needs Intent.guildMembers, '
            'which is not in INTENT.',
      ]);
    });

    test('is empty when the intent is requested', () {
      final check = IntentCheck(
        intents: Intent.guildMembers,
        listened: {Event.guildMemberAdd},
      );

      expect(check.missing, isEmpty);
    });

    test('joins alternatives with or', () {
      final check = IntentCheck(intents: 0, listened: {Event.typing});

      expect(check.missing, [
        'typing will never be called: it needs Intent.guildMessageTyping or '
            'Intent.directMessageTyping, which is not in INTENT.',
      ]);
    });

    test('one alternative is enough', () {
      final check = IntentCheck(
        intents: Intent.directMessageTyping,
        listened: {Event.typing},
      );

      expect(check.missing, isEmpty);
    });

    test('ignores events that need no intent', () {
      final check = IntentCheck(
        intents: 0,
        listened: {
          Event.ready,
          Event.guildButtonClick,
          Event.entitlementCreate,
        },
      );

      expect(check.missing, isEmpty);
    });

    test('ignores events that are not listened', () {
      final check = IntentCheck(intents: 0, listened: <Event>{});

      expect(check.missing, isEmpty);
    });

    test('private and guild messages use different intents', () {
      final check = IntentCheck(
        intents: Intent.guildMessages,
        listened: {Event.guildMessageCreate, Event.privateMessageCreate},
      );

      expect(check.missing, hasLength(1));
      expect(check.missing.single, startsWith('privateMessageCreate'));
    });

    test('message content never blocks a message event', () {
      final check = IntentCheck(
        intents: Intent.guildMessages,
        listened: {Event.guildMessageCreate},
      );

      expect(check.missing, isEmpty);
    });
  });

  group('unused', () {
    test('reports a privileged intent that nothing uses', () {
      final check = IntentCheck(
        intents: Intent.guildPresences,
        listened: {Event.ready},
      );

      expect(check.unused, [
        'Intent.guildPresences is privileged and no handler needs it. '
            'Remove it if you do not read presences.',
      ]);
    });

    test('reports each unused privileged intent', () {
      final check = IntentCheck(intents: Intent.all, listened: <Event>{});

      expect(check.unused, hasLength(3));
      expect(check.unused[0], contains('Intent.guildMembers'));
      expect(check.unused[1], contains('Intent.guildPresences'));
      expect(check.unused[2], contains('Intent.messageContent'));
    });

    test('guildMembers is used by a member event', () {
      final check = IntentCheck(
        intents: Intent.guildMembers,
        listened: {Event.guildMemberUpdate},
      );

      expect(check.unused, isEmpty);
    });

    test('guildPresences is used by a presence event', () {
      final check = IntentCheck(
        intents: Intent.guildPresences,
        listened: {Event.guildPresenceUpdate},
      );

      expect(check.unused, isEmpty);
    });

    test('messageContent is used by a message create or update event', () {
      for (final event in [
        Event.guildMessageCreate,
        Event.guildMessageUpdate,
        Event.privateMessageCreate,
        Event.privateMessageUpdate,
      ]) {
        final check = IntentCheck(
          intents: Intent.messageContent,
          listened: {event},
        );

        expect(check.unused, isEmpty, reason: event.name);
      }
    });

    test('messageContent is not used by a message delete event', () {
      final check = IntentCheck(
        intents: Intent.messageContent,
        listened: {Event.guildMessageDelete},
      );

      expect(check.unused, hasLength(1));
    });

    test('a privileged intent that is not requested is not reported', () {
      final check = IntentCheck(intents: Intent.guilds, listened: <Event>{});

      expect(check.unused, isEmpty);
    });
  });

  group('mapping', () {
    final table = <Event, int>{
      Event.inviteCreate: Intent.guildInvites,
      Event.inviteDelete: Intent.guildInvites,
      Event.guildAuditLog: Intent.guildModeration,
      Event.guildCreate: Intent.guilds,
      Event.guildUpdate: Intent.guilds,
      Event.guildDelete: Intent.guilds,
      Event.guildMessageCreate: Intent.guildMessages,
      Event.guildMessageDeleteBulk: Intent.guildMessages,
      Event.guildChannelCreate: Intent.guilds,
      Event.guildChannelPinsUpdate: Intent.guilds,
      Event.privateChannelPinsUpdate: Intent.directMessages,
      Event.guildWebhooksUpdate: Intent.guildWebhooks,
      Event.guildMemberRemove: Intent.guildMembers,
      Event.guildBanAdd: Intent.guildModeration,
      Event.guildPresenceUpdate: Intent.guildPresences,
      Event.guildEmojisUpdate: Intent.guildEmojisAndStickers,
      Event.guildStickersUpdate: Intent.guildEmojisAndStickers,
      Event.guildRoleCreate: Intent.guilds,
      Event.guildThreadCreate: Intent.guilds,
      Event.guildMessageReactionAdd: Intent.guildMessageReactions,
      Event.privateMessageReactionAdd: Intent.directMessageReactions,
      Event.guildPollVoteAdd: Intent.guildMessagePolls,
      Event.privatePollVoteRemove: Intent.directMessagePolls,
      Event.guildRuleCreate: Intent.autoModerationConfiguration,
      Event.guildRuleExecution: Intent.autoModerationExecution,
      Event.privateMessageCreate: Intent.directMessages,
      Event.voiceStateUpdate: Intent.guildVoiceStates,
      Event.voiceJoin: Intent.guildVoiceStates,
      Event.guildVoiceChannelEffectSend: Intent.guildVoiceStates,
      Event.guildIntegrationCreate: Intent.guildIntegrations,
      Event.guildScheduledEventCreate: Intent.guildScheduledEvents,
      Event.guildStageInstanceCreate: Intent.guilds,
      Event.guildSoundboardSoundCreate: Intent.guildEmojisAndStickers,
    };

    for (final entry in table.entries) {
      test('${entry.key.name} needs the right intent', () {
        expect(
          IntentCheck(intents: entry.value, listened: {entry.key}).missing,
          isEmpty,
        );
        expect(
          IntentCheck(
            intents: Intent.all & ~entry.value,
            listened: {entry.key},
          ).missing,
          isNotEmpty,
        );
      });
    }

    for (final event in [
      Event.ready,
      Event.userUpdate,
      Event.guildButtonClick,
      Event.guildModalSubmit,
      Event.guildTextSelect,
      Event.privateButtonClick,
      Event.entitlementCreate,
      Event.subscriptionUpdate,
      Event.guildMemberChunk,
    ]) {
      test('${event.name} needs no intent', () {
        expect(IntentCheck(intents: 0, listened: {event}).missing, isEmpty);
      });
    }

    test('every event can be checked', () {
      expect(
        () => IntentCheck(intents: 0, listened: Event.values.toSet()).missing,
        returnsNormally,
      );
    });
  });
}
