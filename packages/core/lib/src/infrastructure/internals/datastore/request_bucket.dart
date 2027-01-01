import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/services/datastore/request_bucket_contract.dart';
import 'package:mineral/src/infrastructure/internals/datastore/rate_limit_registry.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_key.dart';
import 'package:mineral/src/infrastructure/io/exceptions/http_status_exception.dart';

typedef RequestAction<T> = Future<Response<T>> Function(
  RequestContract request,
);

const Duration _maxRetryAfter = Duration(minutes: 10);

Duration resolveRetryAfter(Object? raw) {
  final parsed = raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
  final seconds = parsed != null && parsed.isFinite && parsed >= 0
      ? parsed
      : 1.0;
  final milliseconds = seconds * 1000 + 50;
  if (milliseconds >= _maxRetryAfter.inMilliseconds) {
    return _maxRetryAfter;
  }
  return Duration(milliseconds: milliseconds.round());
}

Object? _decodeErrorBody(String raw) {
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}

enum QueueableRequestStatus { init, success, error, rateLimit, pending }

final class QueueableRequest<T> {
  static const int _maxRateLimitRetries = 5;

  LoggerContract get _logger => bucket.logger;

  final RequestBucket bucket;
  final Completer<T> completer;
  final RequestContract query;
  final String method;
  final RequestAction<T> request;

  DateTime? retryAt;
  QueueableRequestStatus status = QueueableRequestStatus.init;

  final Exception Function(Response)? _onError;
  final void Function(T)? _onSuccess;
  final void Function(Duration)? _onRateLimit;

  QueueableRequest(
    this.bucket,
    this.method,
    this.query,
    this.request,
    this.completer,
    this._onError,
    this._onSuccess,
    this._onRateLimit,
  );

  Future<void> execute() async {
    final route = RouteKey(method, query.url.path);
    final httpStatus = bucket.client.status;

    try {
      for (var attempt = 0; attempt < _maxRateLimitRetries; attempt++) {
        // Loop on [reserve] rather than computing the delay once: it
        // atomically decrements the bucket's `remaining` count when it
        // authorises dispatch, so concurrent callers on the same bucket
        // cannot all observe the same stale value and all fire (A24).
        // After each wait we must re-evaluate — reusing a delay computed
        // before the wait is exactly what let every queued waiter resume
        // together and re-exhaust the bucket at the reset instant.
        while (true) {
          final delay = bucket.registry.reserve(route);
          if (delay <= Duration.zero) {
            break;
          }
          await Future<void>.delayed(delay);
        }

        status = QueueableRequestStatus.pending;
        final Response<T> response;
        try {
          response = await request(query);
        } on http.ClientException catch (e) {
          throw HttpException('${e.message} for ${route.redactedString}');
        } on SocketException catch (e) {
          throw HttpException('${e.message} for ${route.redactedString}');
        }

        bucket.registry.updateFromHeaders(route, response.headers);

        if (httpStatus.isSuccess(response.statusCode)) {
          status = QueueableRequestStatus.success;
          try {
            _onSuccess?.call(response.body);
            completer.complete(response.body);
            // ignore: avoid_catching_errors, surface type mismatch as a proper HttpException
          } on TypeError catch (e) {
            completer.completeError(
              HttpException(
                'Response body type mismatch: expected $T, '
                'got ${response.body.runtimeType}. $e',
              ),
            );
          }
          return;
        } else if (httpStatus.isRateLimit(response.statusCode)) {
          final body = _decodeErrorBody(response.bodyString);
          final isGlobal = body is Map && body['global'] == true;
          final retryAfter = body is Map ? body['retry_after'] : null;
          final retryDelay = resolveRetryAfter(retryAfter);

          if (retryDelay >= _maxRetryAfter) {
            _logger.warn(
              'Rate limit retry_after on ${route.redactedString} '
              'clamped from $retryAfter to ${_maxRetryAfter.inSeconds}s',
            );
          }

          if (isGlobal) {
            bucket.registry.lockGlobal(retryDelay);
          } else {
            bucket.registry.lockRoute(route, retryDelay);
          }

          _logger.warn(
            'Rate limit reached on ${route.redactedString} '
            '(attempt ${attempt + 1}/$_maxRateLimitRetries, '
            '${isGlobal ? 'global' : 'bucket'}). '
            'Retrying in ${retryDelay.inMilliseconds}ms',
          );

          status = QueueableRequestStatus.rateLimit;
          retryAt = DateTime.now().add(retryDelay);

          _onRateLimit?.call(retryDelay);
          await Future<void>.delayed(retryDelay);
          continue;
        } else if (httpStatus.isError(response.statusCode)) {
          status = QueueableRequestStatus.error;
          final exception =
              _onError?.call(response) ??
              HttpStatusException(
                response.statusCode,
                response.bodyString,
                message:
                    'Request failed with status ${response.statusCode} '
                    'for ${route.redactedString}: ${response.bodyString}',
              );
          completer.completeError(exception);
          return;
        } else {
          // Defense in depth: [HttpClientStatus] classifies by range, so
          // every status should already match one of the branches above.
          // If a future classifier ever leaves a gap, fail loudly instead
          // of silently falling through and re-issuing the request.
          status = QueueableRequestStatus.error;
          completer.completeError(
            HttpException(
              'Unclassified response status ${response.statusCode} '
              'for ${route.redactedString}: ${response.bodyString}',
            ),
          );
          return;
        }
      }

      status = QueueableRequestStatus.error;
      completer.completeError(
        HttpException('Rate limit retry cap ($_maxRateLimitRetries) reached'),
      );
    } on Object catch (error, stackTrace) {
      if (!completer.isCompleted) {
        status = QueueableRequestStatus.error;
        completer.completeError(error, stackTrace);
      }
    } finally {
      bucket.queue.remove(this);
      if (!completer.isCompleted) {
        status = QueueableRequestStatus.error;
        completer.completeError(
          HttpException(
            'Request for ${route.redactedString} terminated '
            'without completing',
          ),
        );
      }
    }
  }
}

final class RequestBucket implements RequestBucketContract {
  final HttpClientContract client;
  final RateLimitRegistry registry;
  final LoggerContract logger;
  final Set<QueueableRequest> queue = {};

  RequestBucket(
    this.client, {
    required this.logger,
    RateLimitRegistry? registry,
  }) : registry = registry ?? RateLimitRegistry();

  @override
  Future<T> get<T>(
    RequestContract request, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) => _send<T>(
    'GET',
    request,
    client.get,
    onSuccess: onSuccess,
    onError: onError,
    onRateLimit: onRateLimit,
  );

  @override
  Future<T> post<T>(
    RequestContract request, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) => _send<T>(
    'POST',
    request,
    client.post,
    onSuccess: onSuccess,
    onError: onError,
    onRateLimit: onRateLimit,
  );

  @override
  Future<T> put<T>(
    RequestContract request, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) => _send<T>(
    'PUT',
    request,
    client.put,
    onSuccess: onSuccess,
    onError: onError,
    onRateLimit: onRateLimit,
  );

  @override
  Future<T> patch<T>(
    RequestContract request, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) => _send<T>(
    'PATCH',
    request,
    client.patch,
    onSuccess: onSuccess,
    onError: onError,
    onRateLimit: onRateLimit,
  );

  @override
  Future<T> delete<T>(
    RequestContract request, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) => _send<T>(
    'DELETE',
    request,
    client.delete,
    onSuccess: onSuccess,
    onError: onError,
    onRateLimit: onRateLimit,
  );

  Future<T> _send<T>(
    String method,
    RequestContract request,
    RequestAction<T> action, {
    void Function(T)? onSuccess,
    Exception Function(Response)? onError,
    void Function(Duration)? onRateLimit,
  }) async {
    final completer = Completer<T>();
    final queueable = QueueableRequest<T>(
      this,
      method,
      request,
      action,
      completer,
      onError,
      onSuccess,
      onRateLimit,
    );
    queue.add(queueable);
    await queueable.execute();
    return completer.future;
  }
}
