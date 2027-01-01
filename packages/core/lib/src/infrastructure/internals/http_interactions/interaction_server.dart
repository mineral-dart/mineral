import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mineral/src/api/common/types/interaction_type.dart';
import 'package:mineral/src/domains/services/logger/logger_contract.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';

/// The HTTP server that Discord sends the interactions to.
final class InteractionServer {
  static const _maxBodyLength = 1024 * 1024;

  static const _maxReading = 256;

  static const _signatureHeader = 'X-Signature-Ed25519';
  static const _timestampHeader = 'X-Signature-Timestamp';

  static const _bodyIsUnread = {
    HttpStatus.requestTimeout,
    HttpStatus.requestEntityTooLarge,
  };

  final InteractionSignature _signature;
  final void Function(Map<String, dynamic> payload) _onInteraction;
  final Duration _bodyTimeout;
  final LoggerContract _logger;

  HttpServer? _server;
  final Queue<Completer<Uint8List?>> _reading = Queue();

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
    try {
      if (_refusalOf(request) case final refusal?) {
        request.response.statusCode = refusal;
        return await _hangUp(request.response);
      }
      await _respond(request);
    } on Object catch (e) {
      _logger.warn('Interaction endpoint: $e');
      await _abandon(request.response);
    }
  }

  int? _refusalOf(HttpRequest request) {
    if (request.method != 'POST') {
      return HttpStatus.methodNotAllowed;
    }
    final signature = _single(request, _signatureHeader);
    if (signature == null ||
        !InteractionSignature.isWellFormed(signature) ||
        _single(request, _timestampHeader) == null) {
      return HttpStatus.unauthorized;
    }
    return null;
  }

  static String? _single(HttpRequest request, String header) =>
      switch (request.headers[header]) {
        [final value] => value,
        _ => null,
      };

  Future<void> _respond(HttpRequest request) async {
    final response = request.response;
    final (status, body, payload) = await _answer(request);
    response.statusCode = status;
    if (body != null) {
      response.headers.contentType = ContentType.json;
      response.write(body);
    }
    if (_bodyIsUnread.contains(status)) {
      return _hangUp(response);
    }
    await response.close();
    if (payload != null) {
      _onInteraction(payload);
    }
  }

  Future<void> _abandon(HttpResponse response) async {
    try {
      response.statusCode = HttpStatus.internalServerError;
      await _hangUp(response);
    } on Object {
      await response.close().catchError((_) {});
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
    final Uint8List? body;
    try {
      body = await _readInTurn(request);
    } on TimeoutException {
      return (HttpStatus.requestTimeout, null, null);
    }
    if (body == null) {
      return (HttpStatus.requestEntityTooLarge, null, null);
    }

    if (!await _signature.verify(
      signature: _single(request, _signatureHeader)!,
      timestamp: _single(request, _timestampHeader)!,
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

  /// The oldest read gives up its place when there are too many: a sender that
  /// keeps its body back cannot hold them all.
  Future<Uint8List?> _readInTurn(HttpRequest request) async {
    final dropped = Completer<Uint8List?>();
    _reading.add(dropped);
    if (_reading.length > _maxReading) {
      _reading.removeFirst().completeError(
        TimeoutException('Too many unfinished requests'),
      );
    }
    try {
      return await Future.any([
        dropped.future,
        _read(request),
      ]).timeout(_bodyTimeout);
    } finally {
      _reading.remove(dropped);
    }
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
