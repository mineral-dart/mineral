import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:mineral/src/infrastructure/services/http/response.dart';
import 'package:test/test.dart';

http.Response _raw(String body) => http.Response(
  body,
  200,
  request: http.Request(
    'GET',
    Uri.parse('https://discord.com/api/v10/invites/abc/target-users'),
  ),
);

void main() {
  group('ResponseImpl body read as String', () {
    test('returns the raw text when the body is not JSON', () {
      final response = ResponseImpl.fromHttpResponse<String>(
        _raw('user_id\n111\n222\n'),
      );

      expect(response.body, 'user_id\n111\n222\n');
    });

    test('returns the raw text when read as Object', () {
      final response = ResponseImpl.fromHttpResponse<Object>(
        _raw('user_id\n111\n'),
      );

      expect(response.body, 'user_id\n111\n');
    });

    test('still throws for a non-JSON body read as a map', () {
      final response = ResponseImpl.fromHttpResponse<Map<String, dynamic>>(
        _raw('user_id\n111\n'),
      );

      expect(() => response.body, throwsA(isA<HttpException>()));
    });
  });
}
