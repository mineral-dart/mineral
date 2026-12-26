import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

/// Discord answered a request with an error status.
final class HttpStatusException extends RecoverableMineralException
    implements HttpException {
  final int statusCode;
  final String body;

  /// The error code Discord put in [body], more precise than [statusCode], or
  /// `null` when the body has none.
  ///
  /// The codes are listed in the Discord documentation, page "Opcodes and
  /// status codes".
  /// ```dart
  /// try {
  ///   final channel = await member.createDm();
  ///   await channel.send(builder);
  /// } on HttpStatusException catch (error) {
  ///   if (error.code != 50007) rethrow; // The member refuses direct messages.
  /// }
  /// ```
  late final int? code = _readCode();

  @override
  Uri? get uri => null;

  HttpStatusException(this.statusCode, this.body, {String? message})
    : super(message ?? 'HTTP $statusCode: $body');

  int? _readCode() {
    try {
      return switch (jsonDecode(body)) {
        {'code': final int code} => code,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
