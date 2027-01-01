import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/client/client_health.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/wss/builders/discord_message_builder.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/io/exceptions/fatal_gateway_exception.dart';

/// Custom close code for library-internal disconnects.
/// Preserves the Discord session (unlike 1000/1001 which invalidate it).
const int _internalCloseCode = 4900;

/// Failed connections to the resume url before the main url is used.
const int _maxResumeUrlAttempts = 3;

const int _maxBackoffExponent = 20;

final class ShardAuthentication implements ShardAuthenticationContract {
  final Shard shard;
  final Random _random;

  int? sequence;
  String? sessionId;
  String? resumeUrl;
  int attempts = 0;
  int _reconnectAttempts = 0;
  bool _pendingResume = false;

  /// True while a reconnect/resume attempt is pending (from entry of
  /// [_reconnectWithStrategy] until just before `shard.init` builds the new
  /// socket). Distinct from [intentionalDisconnect] and [shuttingDown]: it
  /// only de-duplicates triggers that arrive during the disconnect/backoff
  /// window, so a second one cannot open a second socket. It is released
  /// before `shard.init` on purpose: a failure of the new connection must
  /// still be able to schedule the next attempt (see chantier A5).
  bool _reconnecting = false;

  /// True only for the brief window in which [_reconnectWithStrategy] is
  /// closing the *current* socket to start a reconnect/resume attempt.
  /// It masks the close/error events that self-disconnect triggers so they
  /// are not mistaken for a fresh, externally-caused disconnect.
  ///
  /// It must NOT stay true for the duration of the whole reconnect attempt:
  /// if the *new* connection then fails (e.g. `WebsocketClientImpl.connect`
  /// swallowing a `SocketException` and reporting it as a close), that
  /// close needs to reach [ShardNetworkErrorContract.dispatch] so another
  /// reconnect gets scheduled — otherwise the shard goes silently dead
  /// after a single failed attempt (see chantier A5).
  bool intentionalDisconnect = false;

  /// True once the process has begun a deliberate, permanent teardown.
  /// Set by [shutdown], which `Kernel.dispose` calls. Distinct from
  /// [intentionalDisconnect] on purpose: that flag is transient and cleared
  /// after every reconnect attempt, while this one stays true for good and
  /// suppresses any further reconnect scheduling.
  bool shuttingDown = false;

  bool _isSessionOpen = false;

  Stopwatch? _pendingHeartbeat;

  Duration? _latency;

  ShardHealth get health => ShardHealth(
    state: switch (this) {
      _ when shuttingDown => ShardState.stopped,
      _ when _isSessionOpen => ShardState.connected,
      _ => ShardState.connecting,
    },
    latency: _latency,
  );

  Timer? _heartbeatTimer;
  Timer? _backoffTimer;
  Completer<void>? _backoff;

  ShardAuthentication(this.shard, {Random? random})
    : _random = random ?? Random();

  @override
  void identify(Map<String, dynamic> payload) {
    intentionalDisconnect = false;
    createHeartbeatTimer(payload['heartbeat_interval'] as int);

    if (_pendingResume) {
      _pendingResume = false;

      final message = ShardMessageBuilder()
        ..setOpCode(OpCode.resume)
        ..append('token', shard.wss.config.token)
        ..append('session_id', sessionId)
        ..append('seq', sequence);

      shard.client.send(message.build(), isUrgent: true);
      return;
    }

    if (shard.wss.config.compress) {
      throw UnsupportedError(
        'compress: true is set but zlib-stream decompression is not implemented. '
        'Set compress: false in your ShardingConfig.',
      );
    }

    final message = ShardMessageBuilder()
      ..setOpCode(OpCode.identify)
      ..append('token', shard.wss.config.token)
      ..append('intents', shard.wss.config.intent)
      ..append('compress', false)
      ..append('large_threshold', shard.wss.config.largeThreshold)
      ..append('shard', [shard.shardIndex, shard.shardCount])
      ..append('properties', {
        'os': Platform.operatingSystem,
        'browser': 'mineral',
        'device': 'mineral',
      });

    shard.client.send(message.build(), isUrgent: true);
  }

  void createHeartbeatTimer(int interval) {
    _heartbeatTimer?.cancel();
    final jitterDelay = Duration(
      milliseconds: (_random.nextDouble() * interval).toInt(),
    );
    _heartbeatTimer = Timer(jitterDelay, () {
      unawaited(
        Future.sync(heartbeat).catchError(shard.networkError.onReconnectError),
      );
      _heartbeatTimer = Timer.periodic(Duration(milliseconds: interval), (
        timer,
      ) {
        unawaited(
          Future.sync(
            heartbeat,
          ).catchError(shard.networkError.onReconnectError),
        );
      });
    });
  }

  /// Sends a heartbeat. When the previous one was never acknowledged, the
  /// connection is dead: it is closed and the session resumed.
  ///
  /// A heartbeat [requested] by Discord is always sent, and does not count as
  /// waiting for an acknowledgement.
  @override
  Future<void> heartbeat({bool requested = false}) async {
    if (!requested && attempts > 0) {
      shard.logger.error('Heartbeat not acknowledged by Discord');
      return resetConnection();
    }

    final message = ShardMessageBuilder()
      ..setOpCode(OpCode.heartbeat)
      ..setPayload(sequence);
    if (!requested) {
      attempts++;
    }
    _pendingHeartbeat = Stopwatch()..start();
    await shard.client.send(message.build(), isUrgent: true);
  }

  @override
  void ack() {
    shard.logger.trace('Received heartbeat ack');
    attempts = 0;
    _latency = _pendingHeartbeat?.elapsed ?? _latency;
    _pendingHeartbeat = null;
  }

  @override
  Future<void> connect() => shard.client.connect();

  void cancelHeartbeat() {
    _heartbeatTimer?.cancel();
  }

  @override
  void shutdown() {
    shuttingDown = true;
    cancelHeartbeat();
    _backoffTimer?.cancel();
    _backoffTimer = null;
    final backoff = _backoff;
    _backoff = null;
    if (backoff != null && !backoff.isCompleted) {
      backoff.complete();
    }
  }

  Future<void> _waitBackoff(Duration delay) {
    final backoff = Completer<void>();
    _backoff = backoff;
    _backoffTimer = Timer(delay, () {
      _backoffTimer = null;
      _backoff = null;
      backoff.complete();
    });
    return backoff.future;
  }

  static Duration backoff(int attempt, Duration maxDelay, Random random) {
    final baseSeconds = min(
      pow(2, min(attempt, _maxBackoffExponent)).toInt(),
      maxDelay.inSeconds,
    );
    final jitter = Duration(milliseconds: random.nextInt(1000));
    return Duration(seconds: baseSeconds) + jitter;
  }

  /// Builds a full gateway URL (host + `?v=` + `encoding=`), mirroring the
  /// formula `WebsocketOrchestrator.createShards` uses for the initial
  /// connection. Discord's `resume_gateway_url` (unlike the `/gateway/bot`
  /// endpoint) is returned WITHOUT a query string, so [resume] must reapply
  /// these params itself or every reconnect after a resume silently loses
  /// version/encoding negotiation (chantier A6) — most visibly with
  /// `encoding=etf`, where Discord then falls back to JSON text frames that
  /// [EtfEncoderStrategy] cannot decode.
  Future<void> _reconnectWithStrategy({
    required String action,
    bool resume = false,
    String? url,
  }) async {
    final logger = shard.logger;
    if (shuttingDown) {
      return;
    }
    if (_reconnecting) {
      logger.warn('$action ${shard.shardName} skipped, attempt in flight');
      return;
    }
    _reconnecting = true;
    _isSessionOpen = false;
    _pendingHeartbeat = null;
    _latency = null;
    var released = false;
    try {
      final maxAttempts = shard.wss.config.maxReconnectAttempts;

      cancelHeartbeat();
      _pendingResume = resume;
      if (!resume) {
        invalidateSession();
      }
      attempts = 0;

      // Only mask the close/error events caused by disconnecting the
      // *current* socket below — not the outcome of the new connection
      // attempt further down. See the `intentionalDisconnect` doc comment.
      intentionalDisconnect = true;
      try {
        await shard.client
            .disconnect(code: _internalCloseCode)
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () => logger.warn(
                'Disconnect of ${shard.shardName} timed out, continuing',
              ),
            );
      } finally {
        intentionalDisconnect = false;
      }

      if (shuttingDown) {
        return;
      }

      _reconnectAttempts++;

      if (maxAttempts != null && _reconnectAttempts > maxAttempts) {
        logger.error(
          'Max reconnect attempts ($maxAttempts) reached for ${shard.shardName}',
        );
        throw FatalGatewayException(
          'Max reconnect attempts ($maxAttempts) reached',
          -1,
        );
      }

      final delay = backoff(
        _reconnectAttempts,
        shard.wss.config.maxReconnectDelay,
        _random,
      );
      final limit = maxAttempts == null ? '' : '/$maxAttempts';
      logger.warn(
        '$action ${shard.shardName} in ${delay.inSeconds}s (attempt $_reconnectAttempts$limit)',
      );
      await _waitBackoff(delay);

      if (!resume && !shuttingDown) {
        await shard.waitForIdentify?.call();
      }

      if (shuttingDown) {
        return;
      }

      _reconnecting = false;
      released = true;

      // `url` is the bare `resume_gateway_url`, only passed by `resume()`.
      // A new session, or a resume url that keeps failing, uses the main url.
      final useResumeUrl =
          url != null && _reconnectAttempts <= _maxResumeUrlAttempts;
      await shard.init(
        url: useResumeUrl ? shard.wss.config.gatewayUrl(url) : shard.gatewayUrl,
      );
      if (shuttingDown) {
        await shard.client.disconnect();
      }
    } finally {
      // Once released, the flag may belong to the next attempt.
      if (!released) {
        _reconnecting = false;
      }
    }
  }

  /// Opens a connection with a new session. Events missed meanwhile are lost.
  @override
  Future<void> reconnect() => _reconnectWithStrategy(action: 'Reconnecting');

  Future<void> resetConnection() => resume();

  /// Opens a connection that continues the current session, so Discord replays
  /// the missed events. Without a session, starts a new one.
  @override
  Future<void> resume() {
    if (shuttingDown) {
      return Future<void>.value();
    }
    if (sessionId == null) {
      shard.logger.trace('No session id to resume, reconnecting instead');
      return reconnect();
    }
    return _reconnectWithStrategy(
      action: 'Resuming',
      resume: true,
      url: resumeUrl,
    );
  }

  void onResumed() {
    _isSessionOpen = true;
    resetReconnectAttempts();
  }

  void resetReconnectAttempts() {
    _reconnectAttempts = 0;
  }

  void invalidateSession() {
    sessionId = null;
    resumeUrl = null;
    sequence = null;
  }

  @override
  void setupRequirements(Map<String, dynamic> payload) {
    _isSessionOpen = true;
    _reconnectAttempts = 0;
    sessionId = payload['session_id'] as String?;
    resumeUrl = payload['resume_gateway_url'] as String?;
  }
}
