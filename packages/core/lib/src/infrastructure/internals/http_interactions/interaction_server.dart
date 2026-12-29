import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mineral/src/api/common/types/interaction_type.dart';
import 'package:mineral/src/domains/services/logger/logger_contract.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';

/// The HTTP server that Discord sends the interactions to.
final class InteractionServer {
  static const _maxBodyLength = 1024 * 1024;

  static const _bodyIsUnread = {
    HttpStatus.methodNotAllowed,
    HttpStatus.requestTimeout,
    HttpStatus.requestEntityTooLarge,
  };

  final InteractionSignature _signature;
  final void Function(Map<String, dynamic> payload) _onInteraction;
  final Duration _bodyTimeout;
  final LoggerContract _logger;

  HttpServer? _server;

  InteractionServer({
    required InteractionSignature signature,
    required void Function(Map<String, dynamic> payload) onInteraction,
    required LoggerContract logger,
    Duration bodyTimeout = const Duration(seconds: 5),
  }) : _signature = signature,
       _onInteraction = onInteraction,
       _logger = logger,
       _bodyTimeout = bodyTimeout;

  /// The port in use, once [open] is done.
  int get port => _server!.port;

  Future<void> open(Object address, int port) async {
    _server = await HttpServer.bind(address, port)
      ..listen(
        (request) => unawaited(_handle(request)),
        onError: (Object e) => _logger.warn('Interaction endpoint: $e'),
      );
  }

  Future<void> close() async => _server?.close();

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final (status, body, payload) = await _answer(request);
      response.statusCode = status;
      if (body != null) {
        response.headers.contentType = ContentType.json;
        response.write(body);
      }
      if (_bodyIsUnread.contains(status)) {
        return await _hangUp(response);
      }
      await response.close();
      if (payload != null) {
        _onInteraction(payload);
      }
    } on Exception catch (e) {
      _logger.warn('Interaction endpoint: $e');
    }
  }

  /// `response.close` would wait for the rest of the body.
  Future<void> _hangUp(HttpResponse response) async {
    response
      ..persistentConnection = false
      ..contentLength = 0;
    final socket = await response.detachSocket();
    await socket.flush();
    socket.destroy();
  }

  Future<(int status, String? body, Map<String, dynamic>? payload)> _answer(
    HttpRequest request,
  ) async {
    if (request.method != 'POST') {
      return (HttpStatus.methodNotAllowed, null, null);
    }

    final Uint8List? body;
    try {
      body = await _read(request).timeout(_bodyTimeout);
    } on TimeoutException {
      return (HttpStatus.requestTimeout, null, null);
    }
    if (body == null) {
      return (HttpStatus.requestEntityTooLarge, null, null);
    }

    final signature = request.headers.value('X-Signature-Ed25519');
    final timestamp = request.headers.value('X-Signature-Timestamp');
    if (signature == null ||
        timestamp == null ||
        !await _signature.verify(
          signature: signature,
          timestamp: timestamp,
          body: body,
        )) {
      return (HttpStatus.unauthorized, null, null);
    }

    final Object? payload;
    try {
      payload = jsonDecode(utf8.decode(body));
    } on FormatException {
      return (HttpStatus.badRequest, null, null);
    }

    return switch (payload) {
      {'type': final int type} when type == InteractionType.ping.value => (
        HttpStatus.ok,
        '{"type":1}',
        null,
      ),
      final Map<String, dynamic> interaction => (
        HttpStatus.accepted,
        null,
        interaction,
      ),
      _ => (HttpStatus.badRequest, null, null),
    };
  }

  Future<Uint8List?> _read(HttpRequest request) async {
    if (request.contentLength > _maxBodyLength) {
      return null;
    }

    final body = BytesBuilder(copy: false);
    await for (final chunk in request) {
      body.add(chunk);
      if (body.length > _maxBodyLength) {
        return null;
      }
    }
    return body.takeBytes();
  }
}
