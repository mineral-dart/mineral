import 'package:mineral/events.dart';
import 'package:test/test.dart';

void main() {
  group('Event.parameters', () {
    test('the guild comes first', () {
      final misplaced = [
        for (final event in Event.values)
          if (event.parameters.indexWhere(
                (p) => p.first == 'Guild' && p.last != 'after',
              )
              case > 0)
            event.name,
      ];

      expect(misplaced, isEmpty);
    });

    test('no parameter is dynamic', () {
      final dynamics = [
        for (final event in Event.values)
          if (event.parameters.any((p) => p.first.contains('dynamic')))
            event.name,
      ];

      expect(dynamics, isEmpty);
    });

    test('a class is named after its event', () {
      final wrong = [
        for (final event in Event.values)
          if ('${event.name[0].toUpperCase()}${event.name.substring(1)}Event' !=
              event.value.toString())
            event.name,
      ];

      expect(wrong, isEmpty);
    });
  });
}
