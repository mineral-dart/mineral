import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  final close = CustomIdPattern('ticket:close:{ticketId}:{silent}');
  final throwsInvalid = throwsA(isA<InvalidComponentException>());

  group('CustomIdPattern.build', () {
    test('puts the values in the custom id', () {
      expect(
        close.build({'ticketId': Snowflake('42'), 'silent': true}),
        'ticket:close:42:true',
      );
    });

    test('refuses a missing or an unknown value', () {
      expect(() => close.build({'ticketId': 42}), throwsInvalid);
      expect(
        () => close.build({'ticketId': 42, 'silent': true, 'other': 1}),
        throwsInvalid,
      );
    });

    test('refuses a value that could not be read back', () {
      final pattern = CustomIdPattern('page:{key}');

      for (final value in ['', 'a:b', '{a', 'a}']) {
        expect(() => pattern.build({'key': value}), throwsInvalid);
      }
    });

    test('refuses more than 100 characters', () {
      final pattern = CustomIdPattern('page:{key}');

      expect(pattern.build({'key': 'a' * 95}), hasLength(100));
      expect(() => pattern.build({'key': 'a' * 96}), throwsInvalid);
    });
  });

  group('CustomIdPattern.parse', () {
    test('reads back every supported type', () {
      final params = close.parse('ticket:close:42:true');

      expect(params.require<String>('ticketId'), '42');
      expect(params.require<Snowflake>('ticketId'), Snowflake('42'));
      expect(params.require<int>('ticketId'), 42);
      expect(params.require<bool>('silent'), isTrue);
    });

    test('refuses a custom id of another shape', () {
      for (final id in [
        'ticket:close:42',
        'ticket:close::true',
        'ticket:close:42:true:more',
        'my-ticket:close:42:true',
        close.pattern,
      ]) {
        expect(() => close.parse(id), throwsInvalid, reason: id);
      }
    });

    test('explains a wrong name or type', () {
      final params = close.parse('ticket:close:abc:true');

      expect(() => params.require<String>('id'), throwsArgumentError);
      expect(() => params.require<int>('ticketId'), throwsArgumentError);
      expect(() => params.require<bool>('ticketId'), throwsArgumentError);
    });

    test('takes the other characters of the pattern literally', () {
      final pattern = CustomIdPattern('a.b|({x})');

      expect(pattern.parse('a.b|(1)').require<int>('x'), 1);
      expect(pattern.matches('aXb|(1)'), isFalse);
    });

    test('wants the same value for a repeated parameter', () {
      final pattern = CustomIdPattern('{a}-{b}-{a}');

      expect(pattern.build({'a': 1, 'b': 2}), '1-2-1');
      expect(pattern.parse('1-2-1').require<int>('b'), 2);
      expect(pattern.matches('1-2-3'), isFalse);
    });
  });

  group('CustomIdPattern.matches', () {
    test('keeps the equality of a custom id without parameter', () {
      final plain = CustomIdPattern('confirm');

      expect(plain.matches('confirm'), isTrue);
      expect(plain.matches('confirm:1'), isFalse);
    });

    test('keeps the equality of an id that holds braces', () {
      expect(CustomIdPattern('{"a":1}').matches('{"a":1}'), isTrue);
      expect(CustomIdPattern('x{y}').matches('x{y}'), isTrue);
    });
  });
}
