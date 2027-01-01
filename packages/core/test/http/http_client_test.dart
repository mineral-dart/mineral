import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:mineral/services.dart' show Request;
import 'package:mineral/src/infrastructure/services/http/http_client.dart';
import 'package:mineral/src/infrastructure/services/http/http_client_config.dart';
import 'package:test/test.dart';

void main() {
  group('HttpClient constructor', () {
    test('accepts an https:// uri', () {
      final config = HttpClientConfigImpl(
        uri: Uri.parse('https://discord.com/api/v10'),
      );
      expect(() => HttpClient(config: config), returnsNormally);
    });

    test('rejects an http:// uri', () {
      final config = HttpClientConfigImpl(
        uri: Uri.parse('http://discord.com/api/v10'),
      );
      expect(() => HttpClient(config: config), throwsArgumentError);
    });

    test('rejects a non-http scheme', () {
      final config = HttpClientConfigImpl(
        uri: Uri.parse('ws://discord.com/api/v10'),
      );
      expect(() => HttpClient(config: config), throwsArgumentError);
    });
  });

  group('HttpClient request timeout', () {
    test('covers the reading of the body', () async {
      final controller = StreamController<List<int>>();
      final fake = _StallingClient(controller.stream);
      final client = http.runWithClient(
        () => HttpClient(
          config: HttpClientConfigImpl(
            uri: Uri.parse('https://discord.com/api/v10'),
            requestTimeout: const Duration(milliseconds: 100),
          ),
        ),
        () => fake,
      );

      await expectLater(
        client.get<Map<String, dynamic>>(Request.json(endpoint: '/foo')),
        throwsA(isA<TimeoutException>()),
      );
      await controller.close();
    });
  });
}

final class _StallingClient extends http.BaseClient {
  final Stream<List<int>> body;

  _StallingClient(this.body);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(body, 200, request: request);
}
