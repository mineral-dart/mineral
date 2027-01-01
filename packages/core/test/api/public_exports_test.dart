import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  test('api.dart exports the thread, audit log, poll and moderation types', () {
    final types = <Type>[
      AuditLog,
      PublicThreadChannel,
      PrivateThreadChannel,
      TriggerType,
      AutoModerationEventType,
      PollAnswerVote<Message>,
    ];

    expect(types, everyElement(isA<Type>()));
    expect(types, hasLength(6));
  });

  test('api.dart exports the audit log actions and the manager types', () {
    final types = <Type>[
      ApplicationCommandPermissionUpdateAuditLog,
      AutoModerationRuleCreateAuditLog,
      ChannelOverwriteCreateAuditLog,
      GuildScheduledEventCreateAuditLog,
      IntegrationCreateAuditLog,
      InviteCreateAuditLog,
      MemberKickAuditLog,
      MessageDeleteAuditLog,
      OnboardingCreateAuditLog,
      StageInstanceCreateAuditLog,
      StickerCreateAuditLog,
      ThreadCreateAuditLog,
      WebhookCreateAuditLog,
      Label,
      OnboardingMode,
      OnboardingPromptType,
      ThreadType,
      MemberVoiceManager,
      ThreadsManager,
      GuildThreadManager,
      ChannelThreadManager,
      ActionMetadata,
      ActionType,
      KeywordPresetType,
      TriggerMetadata,
      ThreadMetadata,
      ComponentFailure,
    ];

    expect(types.toSet(), hasLength(27));
  });
}
