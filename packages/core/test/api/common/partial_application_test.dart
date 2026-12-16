import 'package:mineral/src/api/common/partial_application.dart';
import 'package:test/test.dart';

void main() {
  test('reads flags when flags_new is absent', () {
    final app = PartialApplication.fromJson({
      'id': '123456789012345678',
      'flags': 8978432,
    });

    expect(app.flags, 8978432);
  });

  test('prefers flags_new over flags', () {
    final app = PartialApplication.fromJson({
      'id': '123456789012345678',
      'flags': 5,
      'flags_new': '8589934592',
    });

    expect(app.flags, 8589934592);
  });

  test('falls back to flags when flags_new is not an integer', () {
    final app = PartialApplication.fromJson({
      'id': '123456789012345678',
      'flags': 5,
      'flags_new': 'oops',
    });

    expect(app.flags, 5);
  });

  test('falls back to flags when flags_new is null', () {
    final app = PartialApplication.fromJson({
      'id': '123456789012345678',
      'flags': 7,
      'flags_new': null,
    });

    expect(app.flags, 7);
  });
}
