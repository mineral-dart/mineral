import 'package:env_guard/env_guard.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';

enum WebsocketEncoder(
  @override final String value,
  final EncodingStrategy Function({required LoggerContract logger}) strategy,
) implements Enumerable {
  json('json', JsonEncoderStrategy.new),
  etf('etf', EtfEncoderStrategy.new),
}
