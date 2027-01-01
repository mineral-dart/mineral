import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/outage_tolerant_cache.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_logger.dart';

final class _FlakyCache implements CacheProviderContract {
  final FakeCacheProvider _cache = FakeCacheProvider();
  bool isDown = false;
  int clears = 0;
  Completer<void>? pendingPut;
  Completer<void>? pendingClear;

  T _up<T>(T Function() command) =>
      isDown ? throw StateError('StreamSink is closed') : command();

  Map<String, dynamic> get store => _cache.store;

  @override
  String get name => 'flaky';

  @override
  FutureOr<Map<String, dynamic>?> get(String? key) =>
      _up(() => _cache.get(key));

  @override
  FutureOr<List<Map<String, dynamic>?>> getMany(List<String> keys) =>
      _up(() => _cache.getMany(keys));

  @override
  FutureOr<Map<String, dynamic>> whereKeyStartsWith(String prefix) =>
      _up(() => _cache.whereKeyStartsWith(prefix));

  @override
  FutureOr<bool> has(String key) => _up(() => _cache.has(key));

  @override
  FutureOr<void> put<T>(String key, T object, {Duration? ttl}) =>
      pendingPut?.future ?? _up(() => _cache.put(key, object, ttl: ttl));

  @override
  FutureOr<void> clear() => _up(() {
    clears++;
    _cache.clear();
    return pendingClear?.future;
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FlakyCache flaky;
  late FakeLogger logger;
  late OutageTolerantCache cache;

  setUp(() {
    flaky = _FlakyCache();
    logger = FakeLogger();
    cache = OutageTolerantCache(flaky, logger);
  });

  test('a read finds nothing while the cache is down', () async {
    await cache.put('a', {'n': 1});
    flaky.isDown = true;

    expect(await cache.get('a'), isNull);
    expect(await cache.getMany(['a', 'b']), [null, null]);
    expect(await cache.has('a'), isFalse);
    expect(await cache.whereKeyStartsWith('a'), isEmpty);
    await expectLater(
      () => cache.getOrFail('a', onFail: () => const FormatException('none')),
      throwsFormatException,
    );
    expect(cache.isAvailable, isFalse);
  });

  test('an outage is logged once, and its end too', () async {
    flaky.isDown = true;
    await cache.get('a');
    await cache.get('a');
    flaky.isDown = false;
    await cache.get('a');
    await cache.get('a');

    expect(logger.errors, hasLength(1));
    expect(logger.infos.where((line) => line.contains('back')), hasLength(1));
    expect(cache.isAvailable, isTrue);
  });

  test('a dropped write clears the cache once it is back', () async {
    await cache.put('member', {'roles': 1});
    flaky.isDown = true;
    await cache.put('member', {'roles': 2});
    flaky.isDown = false;

    await Future.wait([cache.get('member'), cache.get('other')]);

    expect(await cache.get('member'), isNull);
    expect(flaky.clears, 1);
  });

  test('a read that failed alone keeps the entries', () async {
    await cache.put('a', {'n': 1});
    flaky.isDown = true;
    await cache.get('a');
    flaky.isDown = false;

    expect(await cache.get('a'), {'n': 1});
    expect(flaky.clears, 0);
  });

  test('a clear that failed is done before the next write', () async {
    await cache.put('old', {'n': 1});
    flaky.isDown = true;
    await cache.clear();
    flaky.isDown = false;
    await cache.put('new', {'n': 2});

    expect(flaky.store.keys, ['new']);
  });

  test('a clear that fails is tried again by the next command', () async {
    flaky.isDown = true;
    await cache.put('a', {'n': 1});
    await cache.get('a');
    flaky.isDown = false;
    await cache.put('a', {'n': 2});

    expect(await cache.get('a'), {'n': 2});
    expect(flaky.clears, 1);
  });

  test('a write lost during the clear asks for another one', () async {
    final latePut = flaky.pendingPut = Completer<void>();
    final late = cache.put('a', {'n': 1});
    await pumpEventQueue();
    flaky
      ..pendingPut = null
      ..isDown = true;
    await cache.put('b', {'n': 1});
    flaky.isDown = false;
    final clear = flaky.pendingClear = Completer<void>();
    final read = cache.get('b');
    await pumpEventQueue();

    latePut.completeError(TimeoutException('late'));
    await late;
    clear.complete();
    await read;
    await cache.get('b');

    expect(flaky.clears, 2);
  });

  test('a value that is not JSON is the fault of the caller', () async {
    await expectLater(
      () => cache.put('a', {'bad': Object()}),
      throwsA(isA<Error>()),
    );
    expect(cache.isAvailable, isTrue);
  });
}
