import 'dart:convert';

import 'package:mineral/services.dart';
// ignore: implementation_imports
import 'package:mineral/src/infrastructure/services/http/header.dart' as infra;

final class RestAnswer {
  final int statusCode;
  final Object body;

  const RestAnswer.ok(this.body) : statusCode = 200;

  RestAnswer.notFound(String message, int code)
    : statusCode = 404,
      body = <String, dynamic>{'message': message, 'code': code};

  Response<T> toResponse<T>(String method, Uri uri) {
    final fitted = body is T || const <dynamic>[] is! T
        ? body
        : const <dynamic>[];
    return _StubResponse<T>(method, uri, statusCode, fitted);
  }
}

final class _StubResponse<T> implements Response<T> {
  @override
  final int statusCode;

  @override
  final Set<infra.Header> headers = const {};

  @override
  final String bodyString;

  @override
  final Uri uri;

  @override
  final String? reasonPhrase = null;

  @override
  final String method;

  @override
  final T body;

  _StubResponse(this.method, this.uri, this.statusCode, Object bodyValue)
    : body = bodyValue as T,
      bodyString = jsonEncode(bodyValue);
}
