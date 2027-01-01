import 'package:mineral/contracts.dart';

final class ShardingConfig({
  @override required final String token,
  @override required final int intent,
  @override required final int version,
  @override required final EncodingStrategy encoding,
  @override final int? shardCount,
  @override final bool compress = false,
  @override final int largeThreshold = 50,
  @override final int? maxReconnectAttempts,
  @override final Duration maxReconnectDelay = const Duration(seconds: 60),
}) implements ShardingConfigContract;
