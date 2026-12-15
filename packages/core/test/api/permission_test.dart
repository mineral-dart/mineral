import 'package:mineral/src/api/common/permission.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:test/test.dart';

void main() {
  group('Permission high bits', () {
    test('exposes the documented values', () {
      expect(Permission.viewCreatorMonetizationAnalytics.value, 1 << 41);
      expect(Permission.useSoundboard.value, 1 << 42);
      expect(Permission.createGuildExpressions.value, 1 << 43);
      expect(Permission.createEvents.value, 1 << 44);
      expect(Permission.useExternalSounds.value, 1 << 45);
      expect(Permission.sendVoiceMessages.value, 1 << 46);
      expect(Permission.sendPolls.value, 1 << 49);
      expect(Permission.useExternalApps.value, 1 << 50);
      expect(Permission.pinMessages.value, 1 << 51);
      expect(Permission.bypassSlowmode.value, 1 << 52);
    });

    test('round-trips through a bitfield string', () {
      final bitfield = listToBitfield([
        Permission.bypassSlowmode,
        Permission.pinMessages,
        Permission.sendMessages,
      ]);
      final parsed = Permissions.fromInt(int.parse(bitfield.toString()));

      expect(
        parsed.list,
        unorderedEquals([
          Permission.bypassSlowmode,
          Permission.pinMessages,
          Permission.sendMessages,
        ]),
      );
      expect(parsed.has(Permission.bypassSlowmode), isTrue);
      expect(parsed.has(Permission.sendPolls), isFalse);
    });

    test('has no duplicated bit values', () {
      final values = Permission.values
          .where((p) => p != Permission.unknown)
          .map((p) => p.value)
          .toList();
      expect(values.toSet(), hasLength(values.length));
    });
  });
}
