import 'dart:async';
import 'dart:collection';
import 'dart:io' as io;

import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/io/exceptions/serialization_exception.dart';
import 'package:mineral/src/infrastructure/services/wss/interceptor.dart';
import 'package:mineral/src/infrastructure/services/wss/send_rate_limiter.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_message.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_requested_message.dart';

abstract interface class WebsocketClient {
  String get name;

  String get url;

  Stream? get stream;

  Interceptor get interceptor;

  Future<void> connect();

  Future<void> disconnect({int? code, String? reason});

  /// An [isUrgent] message goes before those the rate limit holds back.
  Future<void> send(String message, {bool isUrgent = false});

  Future<void> listen(void Function(WebsocketMessage) callback);
}

final class WebsocketClientImpl implements WebsocketClient {
  io.WebSocket? _channel;
  StreamSubscription<dynamic>? _channelListener;
  final void Function(Object payload)? _onError;
  final void Function(int? exitCode)? _onClose;
  final void Function(WebsocketMessage)? _onOpen;
  void Function(WebsocketMessage)? _onMessage;

  final LoggerContract _logger;

  final Duration _timeout;

  final SendRateLimiter _rateLimiter;
  final Queue<Object> _sendQueue = Queue<Object>();
  Timer? _drainTimer;

  @override
  final Interceptor interceptor = InterceptorImpl();

  @override
  final String name;

  @override
  final String url;

  @override
  Stream? stream;

  WebsocketClientImpl({
    required this.url,
    required LoggerContract logger,
    this.name = 'default',
    void Function(Object payload)? onError,
    void Function(int? exitCode)? onClose,
    void Function(WebsocketMessage)? onOpen,
    Duration timeout = const Duration(seconds: 30),
    SendRateLimiter? rateLimiter,
  }) : _logger = logger,
       _rateLimiter = rateLimiter ?? SendRateLimiter(),
       _timeout = timeout,
       _onError = onError,
       _onClose = onClose,
       _onOpen = onOpen;

  @override
  Future<void> connect() async {
    try {
      _channel = await _open();
      stream = _channel!.asBroadcastStream();

      _rateLimiter.reset();

      _channelListener = stream!.listen(
        (dynamic message) => _handleMessage(_onMessage, message),
        onError: (Object err) {
          _onError?.call({
            'error': err,
            'code': _channel?.closeCode,
            'reason': _channel?.closeReason,
          });
        },
        onDone: () {
          _onClose?.call(_channel?.closeCode);
        },
      );

      if (_onOpen != null) {
        final firstMessage = await _firstMessage();
        if (firstMessage != null) {
          await _handleMessage(_onOpen, firstMessage);
        }
      }
    } on TimeoutException catch (err) {
      _logger.error('WebSocket connection timed out: $err');
      await _abandon();
      _onClose?.call(1006);
    } on io.WebSocketException catch (err) {
      _logger.error('WebSocket connection failed: $err');
      _onClose?.call(1006);
    } on io.SocketException catch (err) {
      _logger.error('Socket connection failed: $err');
      _onClose?.call(1006);
    }
  }

  Future<io.WebSocket> _open() {
    final pending = io.WebSocket.connect(url);
    return pending.timeout(
      _timeout,
      onTimeout: () {
        unawaited(
          pending.then((socket) => socket.close(), onError: (Object _) {}),
        );
        throw TimeoutException('Opening $url', _timeout);
      },
    );
  }

  Future<dynamic> _firstMessage() async {
    final messages = await stream?.take(1).toList().timeout(_timeout);
    return messages?.firstOrNull;
  }

  Future<void> _abandon() async {
    _stopDraining();
    final listener = _channelListener;
    _channelListener = null;
    await listener?.cancel();
    _channel?.close().ignore();
  }

  @override
  Future<void> disconnect({int? code = 1000, String? reason}) async {
    _stopDraining();
    await _channelListener?.cancel();
    await _channel?.close(code, reason);
  }

  @override
  Future<void> listen(void Function(WebsocketMessage) callback) async {
    _onMessage = callback;
  }

  Future<void> _handleMessage(dynamic callback, dynamic message) async {
    try {
      final interceptedMessage = await _handleMessageInterceptors(
        WebsocketMessageImpl(
          channelName: name,
          originalContent: message,
          content: message,
        ),
      );
      callback(interceptedMessage);
    } on SerializationException catch (e) {
      _logger.warn('Dropping malformed gateway frame: $e');
      // Defense-in-depth for chantier A16: an encoding strategy is expected
      // to convert decode failures into SerializationException (see
      // EtfEncoderStrategy), but should a raw Error (RangeError,
      // StackOverflowError, ...) still slip through this interceptor chain,
      // one malformed frame must not kill the isolate.
      // ignore: avoid_catching_errors
    } on Error catch (e) {
      _logger.warn('Dropping malformed gateway frame (unexpected error): $e');
    }
  }

  @override
  Future<void> send(String message, {bool isUrgent = false}) async {
    final interceptedMessage = await _handleRequestedMessageInterceptors(
      WebsocketRequestedMessageImpl(channelName: name, content: message),
    );

    switch (_channel?.readyState) {
      case io.WebSocket.open:
        final content = interceptedMessage.content as Object;
        if (isUrgent && _rateLimiter.acquire(isUrgent: true) == null) {
          _channel?.add(content);
          return;
        }
        _sendQueue.add(content);
        _drainQueue();
      case io.WebSocket.closed:
        _logger.warn('$name: dropping outbound message, socket closed');
    }
  }

  void _stopDraining() {
    _drainTimer?.cancel();
    _drainTimer = null;
    _sendQueue.clear();
  }

  void _drainQueue() {
    while (_sendQueue.isNotEmpty && _channel?.readyState == io.WebSocket.open) {
      final wait = _rateLimiter.acquire();
      if (wait != null) {
        _drainTimer ??= Timer(wait, () {
          _drainTimer = null;
          _drainQueue();
        });
        return;
      }
      _channel?.add(_sendQueue.removeFirst());
    }
  }

  Future<WebsocketMessage> _handleMessageInterceptors(
    WebsocketMessage message,
  ) async {
    for (final interceptor in interceptor.message) {
      message = await interceptor(message);
    }

    return message;
  }

  Future<WebsocketRequestedMessage> _handleRequestedMessageInterceptors(
    WebsocketRequestedMessage message,
  ) async {
    for (final interceptor in interceptor.request) {
      message = await interceptor(message);
    }

    return message;
  }
}
