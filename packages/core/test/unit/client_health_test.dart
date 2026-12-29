import 'dart:io';

import 'package:mineral/api.dart';
import 'package:test/test.dart';

import 'fixtures/offline_client.dart';

ClientHealth _health(List<ShardState> states, {bool isStarted = true}) =>
    ClientHealth(
      isStarted: isStarted,
      shards: {
        for (final (index, state) in states.indexed)
          index: ShardHealth(state: state),
      },
    );

void main() {
  test('is ready when every shard of a started client is connected', () {
    expect(
      _health([ShardState.connected, ShardState.connected]).isReady,
      isTrue,
    );
    expect(
      _health([ShardState.connected, ShardState.connecting]).isReady,
      isFalse,
    );
    expect(
      _health([ShardState.connected, ShardState.stopped]).isReady,
      isFalse,
    );
    expect(_health([]).isReady, isFalse);
    expect(_health([ShardState.connected], isStarted: false).isReady, isFalse);
  });

  test('a client that was not started is not ready', () {
    final root = Directory.systemTemp.createTempSync('client_health_test');
    addTearDown(() => root.deleteSync(recursive: true));

    final health = offlineClient(root).health;

    expect(health.shards, isEmpty);
    expect(health.isReady, isFalse);
  });
}
