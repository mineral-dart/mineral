import 'package:mineral/api.dart';
import 'package:mineral_cache/providers/memory.dart';
import 'package:test/test.dart';

final class _Badge {
  final String name;

  _Badge(this.name);

  Map<String, dynamic> toJson() => {'name': name};
}

void main() {
  late MemoryProvider provider;

  setUp(() => provider = MemoryProvider(env));

  test('nested values are copied on put and on get', () {
    final original = {
      'roles': ['a', 'b'],
      'user': {
        'tags': ['x'],
      },
    };
    provider.put('k', original);

    (original['roles'] as List).add('c');
    ((original['user'] as Map)['tags'] as List).add('y');
    final first = provider.get('k')!;
    (first['roles'] as List).add('d');
    ((first['user'] as Map)['tags'] as List).clear();

    expect(provider.get('k'), {
      'roles': ['a', 'b'],
      'user': {
        'tags': ['x'],
      },
    });
  });

  test('the copy has the types of a decoded JSON', () {
    provider.put('k', <String, Object?>{
      'names': <String>['a'],
      'counts': <String, int>{'a': 1},
      'ratio': 1.5,
      'flag': true,
      'none': null,
    });

    final value = provider.get('k')!;

    expect(value, isA<Map<String, dynamic>>());
    expect(value['names'].runtimeType.toString(), 'List<dynamic>');
    expect(
      value['counts'].runtimeType.toString(),
      contains('Map<String, dynamic>'),
    );
    expect(value, {
      'names': ['a'],
      'counts': {'a': 1},
      'ratio': 1.5,
      'flag': true,
      'none': null,
    });
  });

  test('scalars come back as they were put', () {
    provider.put('text', 'value');

    expect(provider.has('text'), isTrue);
    expect(provider.inspect()['text'], 'value');
  });

  test('an object with toJson is stored as its JSON', () {
    provider.put('k', {
      'badges': [_Badge('early')],
      'main': _Badge('staff'),
    });

    expect(provider.get('k'), {
      'badges': [
        {'name': 'early'},
      ],
      'main': {'name': 'staff'},
    });
  });

  test('a value that is not JSON is refused', () {
    expect(() => provider.put('k', {'at': Object()}), throwsA(anything));
    expect(() => provider.put('k', {'n': double.nan}), throwsA(anything));
    expect(
      () => provider.put('k', {
        'perms': {1: 'read'},
      }),
      throwsA(anything),
    );
    expect(provider.has('k'), isFalse);
  });
}
