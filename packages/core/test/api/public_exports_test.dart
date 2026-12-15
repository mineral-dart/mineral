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
}
