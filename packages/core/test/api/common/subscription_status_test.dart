import 'package:mineral/src/api/common/monetization/subscription_status.dart';
import 'package:test/test.dart';

void main() {
  group('SubscriptionStatus', () {
    test('maps the integers Discord returns', () {
      expect(SubscriptionStatus.from(0), SubscriptionStatus.active);
      expect(SubscriptionStatus.from(1), SubscriptionStatus.inactive);
      expect(SubscriptionStatus.from(2), SubscriptionStatus.ending);
    });
  });
}
