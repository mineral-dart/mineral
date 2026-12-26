import 'dart:io';

import 'package:mineral/src/domains/events/event.dart';
import 'package:test/test.dart';

void main() {
  group('Event enum', () {
    test('has at least 60 event types', () {
      expect(Event.values.length, greaterThanOrEqualTo(60));
    });

    test('every event has a non-null value type', () {
      for (final event in Event.values) {
        expect(
          event.value,
          isNotNull,
          reason: '${event.name} should have a value type',
        );
      }
    });

    test('every event has a non-empty parameters list', () {
      for (final event in Event.values) {
        expect(
          event.parameters,
          isNotEmpty,
          reason: '${event.name} should have at least one parameter',
        );
      }
    });

    test('every parameter has format [type, name]', () {
      for (final event in Event.values) {
        for (final param in event.parameters) {
          expect(
            param,
            hasLength(2),
            reason: '${event.name} parameter should have [type, name] format',
          );
          expect(
            param[0],
            isA<String>(),
            reason: '${event.name} parameter type should be a String',
          );
          expect(
            param[1],
            isA<String>(),
            reason: '${event.name} parameter name should be a String',
          );
          expect(
            param[0],
            isNotEmpty,
            reason: '${event.name} parameter type should not be empty',
          );
          expect(
            param[1],
            isNotEmpty,
            reason: '${event.name} parameter name should not be empty',
          );
        }
      }
    });

    test('the parameters are those of the handler', () {
      final signatures = _handlerSignatures();

      for (final event in Event.values) {
        expect(
          [for (final [type, name] in event.parameters) '$type $name'],
          signatures[event.name],
          reason: 'parameters of ${event.name}',
        );
      }
    });

    group('event categories', () {
      test('guild events exist', () {
        final guildEvents = Event.values.where(
          (e) => e.name.startsWith('guild'),
        );
        expect(guildEvents.length, greaterThanOrEqualTo(40));
      });

      test('private events exist', () {
        final privateEvents = Event.values.where(
          (e) => e.name.startsWith('private'),
        );
        expect(privateEvents.length, greaterThanOrEqualTo(10));
      });

      test('voice events exist', () {
        final voiceEvents = Event.values.where(
          (e) => e.name.startsWith('voice'),
        );
        expect(voiceEvents.length, greaterThanOrEqualTo(4));
      });

      test('common events exist', () {
        expect(Event.values.contains(Event.ready), isTrue);
        expect(Event.values.contains(Event.typing), isTrue);
        expect(Event.values.contains(Event.inviteCreate), isTrue);
        expect(Event.values.contains(Event.inviteDelete), isTrue);
      });
    });

    group('all event names are unique', () {
      test('no duplicate event names', () {
        final names = Event.values.map((e) => e.name).toSet();
        expect(names.length, Event.values.length);
      });
    });
  });
}

/// The parameters of each `handle` method declared in the event contracts,
/// keyed by event name. The type argument `T` of the modal events is `dynamic`
/// in [Event.value], so it is `dynamic` here too.
Map<String, List<String>> _handlerSignatures() {
  final declaration = RegExp(
    r'Event get event => Event\.(\w+);.*?FutureOr<void> handle\((.*?)\);',
    dotAll: true,
  );
  final separator = RegExp(r',(?![^<]*>)');

  return {
    for (final file in Directory(
      'lib/src/domains/events/contracts',
    ).listSync().whereType<File>())
      for (final match in declaration.allMatches(file.readAsStringSync()))
        match[1]!: [
          for (final parameter in match[2]!.split(separator))
            if (parameter.trim().isNotEmpty)
              parameter.trim().replaceFirst(RegExp(r'^T '), 'dynamic '),
        ],
  };
}
