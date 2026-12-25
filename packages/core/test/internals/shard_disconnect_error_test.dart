import 'package:mineral/src/domains/services/wss/constants/shard_disconnect_error.dart';
import 'package:test/test.dart';

void main() {
  group('ShardDisconnectError', () {
    test('code 1005 exists in enum', () {
      final error = ShardDisconnectError.values
          .where((e) => e.code == 1005)
          .firstOrNull;

      expect(error, isNotNull);
      expect(error, ShardDisconnectError.noStatusReceived);
    });

    test('only codes that end the session start a new one', () {
      final newSession = ShardDisconnectError.values
          .where((e) => e.action == DisconnectAction.reconnect)
          .map((e) => e.code);

      expect(newSession, unorderedEquals([1000, 4005, 4007, 4009]));
    });

    test('fatal Discord codes have fatal action', () {
      const fatalCodes = [4004, 4010, 4011, 4012, 4013, 4014];

      for (final code in fatalCodes) {
        final error = ShardDisconnectError.values
            .where((e) => e.code == code)
            .first;

        expect(
          error.action,
          DisconnectAction.fatal,
          reason: '${error.name} ($code) should be fatal',
        );
      }
    });

    test('every enum value has a non-empty message', () {
      for (final error in ShardDisconnectError.values) {
        expect(
          error.message,
          isNotEmpty,
          reason: '${error.name} should have a message',
        );
      }
    });
  });
}
