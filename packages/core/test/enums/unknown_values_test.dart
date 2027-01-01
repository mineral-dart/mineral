import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  test('WebhookType keeps an unknown value', () {
    expect(WebhookType.of(99), WebhookType.unknown);
    expect(WebhookType.of(1), WebhookType.incoming);
  });

  test('GuildScheduledEventStatus keeps an unknown value', () {
    expect(GuildScheduledEventStatus.of(99), GuildScheduledEventStatus.unknown);
    expect(GuildScheduledEventStatus.of(2), GuildScheduledEventStatus.active);
  });

  test('GuildScheduledEventEntityType keeps an unknown value', () {
    expect(
      GuildScheduledEventEntityType.of(99),
      GuildScheduledEventEntityType.unknown,
    );
    expect(
      GuildScheduledEventEntityType.of(2),
      GuildScheduledEventEntityType.voice,
    );
  });

  test('GuildScheduledEventPrivacyLevel keeps an unknown value', () {
    expect(
      GuildScheduledEventPrivacyLevel.of(99),
      GuildScheduledEventPrivacyLevel.unknown,
    );
    expect(
      GuildScheduledEventPrivacyLevel.of(2),
      GuildScheduledEventPrivacyLevel.guildOnly,
    );
  });

  test('InviteType keeps an unknown value', () {
    expect(InviteType.of(99), InviteType.unknown);
    expect(InviteType.of(2), InviteType.friend);
  });

  test('InviteTargetType keeps an unknown value', () {
    expect(InviteTargetType.of(99), InviteTargetType.unknown);
    expect(InviteTargetType.of(0), InviteTargetType.stream);
  });

  test('Presence reads an unknown status as offline', () {
    final presence = Presence.fromJson({
      'activities': <Object>[],
      'status': 'invisible2',
    });
    expect(presence.status, StatusType.offline);
    expect(
      Presence.fromJson({'activities': <Object>[], 'status': 'idle'}).status,
      StatusType.idle,
    );
  });
}
