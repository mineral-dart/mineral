import 'dart:async';
import 'dart:convert';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/utils/redact.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/infrastructure/internals/wss/dispatchers/shard_authentication.dart';
import 'package:mineral/src/infrastructure/internals/wss/dispatchers/shard_data.dart';
import 'package:mineral/src/infrastructure/internals/wss/dispatchers/shard_network_error.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_client.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_message.dart';

final class Shard implements ShardContract {
  @override
  final String shardName;

  @override
  final WebsocketOrchestratorContract wss;

  @override
  late WebsocketClient client;

  @override
  late final ShardAuthentication authentication;

  final int shardIndex;
  final int shardCount;

  final LoggerContract logger;

  /// The url of the current connection. Differs from [gatewayUrl] while a
  /// session is resumed.
  String url;

  /// The url Discord gave for new sessions.
  final String gatewayUrl;

  /// Completes when Discord accepts a new session for this shard.
  final Future<void> Function()? waitForIdentify;

  late final ShardData dispatchEvent;

  late final ShardNetworkError networkError;

  Shard({
    required this.shardName,
    required this.shardIndex,
    required this.shardCount,
    required this.url,
    required this.wss,
    required this.logger,
    required RunningStrategy strategy,
    this.waitForIdentify,
  }) : gatewayUrl = url {
    authentication = ShardAuthentication(this);
    networkError = ShardNetworkError(this);
    dispatchEvent = ShardData(this, strategy);
  }

  @override
  Future<void> init({String? url}) async {
    if (url != null) {
      this.url = url;
    }

    client = WebsocketClientImpl(
      name: shardName,
      url: this.url,
      logger: logger,
      onError: (error) {
        logger.error('WebSocket error: $error');
        if (error is Map && error['code'] is int) {
          networkError.dispatch(error['code']);
        } else {
          networkError.dispatch(null);
        }
      },
      onClose: networkError.dispatch,
      onOpen: (message) {
        if (message.content case ShardMessage(:final payload)) {
          logger.trace(
            () => jsonEncode(
              redactSensitiveFields(payload as Map<String, dynamic>),
            ),
          );
        }
      },
    );

    client.interceptor.message
      ..add(wss.config.encoding.decode)
      ..add(traceInbound);

    client.interceptor.request.add(wss.config.encoding.encode);

    await client.listen(handleGatewayMessage);

    await authentication.connect();
  }

  WebsocketMessage traceInbound(WebsocketMessage message) {
    final logPayload = message.content.payload;
    logger.trace(
      () => {
        'shard': shardName,
        'message': logPayload is Map<String, dynamic>
            ? redactSensitiveFields(logPayload)
            : logPayload,
      },
    );
    return message;
  }

  /// Routes a single decoded gateway message by opcode.
  ///
  /// Extracted out of [init] so it can be exercised directly in tests
  /// without requiring a live WebSocket connection.
  ///
  /// [ShardAuthenticationContract.reconnect], `.resume()` and `.heartbeat()`
  /// all return `Future<void>`. Calling them bare here would discard that
  /// Future: the synchronous try/catch below cannot observe an async
  /// failure, so a [FatalGatewayException] thrown once
  /// `maxReconnectAttempts` is exceeded (or any other async error) would
  /// become an unhandled error in the root zone and kill the host process
  /// (chantier A7). Wrapping each in `unawaited(Future.sync(...).catchError(
  /// networkError.onReconnectError))` — the same policy already used by
  /// [ShardNetworkError.dispatch] — routes fatal errors to the graceful
  /// shutdown path instead.
  void handleGatewayMessage(WebsocketMessage message) {
    if (message.content case ShardMessage(
      opCode: final code,
      payload: final payload,
    )) {
      try {
        switch (code) {
          case OpCode.hello:
            if (payload is! Map<String, dynamic>) {
              logger.error(
                'OpCode.hello: expected Map payload, got ${payload.runtimeType}',
              );
              break;
            }
            authentication.identify(payload);
          case OpCode.heartbeatAck:
            authentication.ack();
          case OpCode.reconnect:
            unawaited(
              Future.sync(
                () => authentication.resume(),
              ).catchError(networkError.onReconnectError),
            );
          case OpCode.invalidSession:
            if (payload == true) {
              unawaited(
                Future.sync(
                  () => authentication.resume(),
                ).catchError(networkError.onReconnectError),
              );
            } else {
              unawaited(
                Future.sync(
                  () => authentication.reconnect(),
                ).catchError(networkError.onReconnectError),
              );
            }
          case OpCode.dispatch:
            dispatchEvent.dispatch(message);
          case OpCode.heartbeat:
            unawaited(
              Future.sync(
                () => authentication.heartbeat(requested: true),
              ).catchError(networkError.onReconnectError),
            );
          default:
            logger.warn('Unknown op code: $code');
        }
        // ignore: avoid_catching_errors, crash-safety boundary for shard message processing
      } on Error catch (e, stackTrace) {
        logger
          ..error('Fatal error processing opcode $code on $shardName: $e')
          ..trace('$stackTrace');
      } on Exception catch (e, stackTrace) {
        logger
          ..error('Error processing opcode $code on $shardName: $e')
          ..trace('$stackTrace');
      }
    }
  }
}
