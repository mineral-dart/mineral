import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  final values = ModalValues({
    'subject': 'hi',
    'urgent': true,
    'size': null,
    'tags': <dynamic>['a', 'b'],
  });

  test('reads a field with its type', () {
    expect(values.require<String>('subject'), 'hi');
    expect(values.get<bool>('urgent'), isTrue);
    expect(values.list<String>('tags'), ['a', 'b']);
  });

  test('a field without a choice is null, and required is refused', () {
    expect(values.get<String>('size'), isNull);
    expect(() => values.require<String>('size'), throwsArgumentError);
    expect(values.has('size'), isTrue);
  });

  test('a field the modal does not have', () {
    expect(values.get<String>('other'), isNull);
    expect(values.list<String>('other'), isEmpty);
    expect(values.has('other'), isFalse);
    expect(() => values.require<String>('other'), throwsArgumentError);
  });

  test('a wrong type is refused with the name of the field', () {
    final mismatch = throwsA(
      isA<ArgumentError>().having((e) => '$e', 'text', contains('urgent')),
    );
    expect(() => values.get<String>('urgent'), mismatch);
    expect(() => values.require<String>('urgent'), mismatch);
    expect(() => values.list<String>('urgent'), mismatch);
    expect(() => values.list<int>('tags'), throwsArgumentError);
  });

  test('toMap gives a copy that cannot change', () {
    expect(values.toMap()['subject'], 'hi');
    expect(() => values.toMap()['subject'] = 'x', throwsUnsupportedError);
  });
}
