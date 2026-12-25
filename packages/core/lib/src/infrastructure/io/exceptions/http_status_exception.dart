import 'dart:io';

import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

/// Discord answered a request with an error status.
final class HttpStatusException extends RecoverableMineralException
    implements HttpException {
  final int statusCode;
  final String body;

  @override
  Uri? get uri => null;

  HttpStatusException(this.statusCode, this.body, {String? message})
    : super(message ?? 'HTTP $statusCode: $body');
}
