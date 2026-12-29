import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

final class FakeShardingConfig implements ShardingConfigContract {
  @override
  String get token => 'test-token';
  @override
  int get intent => Intent.all;
  @override
  bool get compress => false;
  @override
  int get version => 10;
  @override
  EncodingStrategy get encoding => throw UnimplementedError();
  @override
  int get largeThreshold => 50;
  @override
  int? get shardCount => 1;
  @override
  int get maxReconnectAttempts => 0;
  @override
  Duration get maxReconnectDelay => Duration.zero;
}
