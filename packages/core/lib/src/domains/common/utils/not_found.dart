import 'dart:io';

import 'package:mineral/src/infrastructure/io/exceptions/entity_not_found_exception.dart';
import 'package:mineral/src/infrastructure/io/exceptions/http_status_exception.dart';

extension NotFoundAsNull<T> on Future<T?> {
  /// Turns the 404 of an unknown item into `null`; other errors still throw.
  Future<T?> nullIfNotFound() async {
    try {
      return await this;
    } on HttpStatusException catch (e) {
      if (e.statusCode == HttpStatus.notFound) {
        return null;
      }
      rethrow;
    }
  }
}

extension OrNotFound<T extends Object> on Future<T?> {
  /// Throws an [EntityNotFoundException] in place of `null`.
  Future<T> orNotFound(String entity, Object? id) async =>
      await this ?? (throw EntityNotFoundException(entity, id));
}
