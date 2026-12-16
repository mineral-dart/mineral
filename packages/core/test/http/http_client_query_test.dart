import 'package:mineral/src/infrastructure/services/http/http_client.dart';
import 'package:mineral/src/infrastructure/services/http/http_client_config.dart';
import 'package:mineral/src/infrastructure/services/http/request.dart';
import 'package:test/test.dart';

final class _Captured implements Exception {
  final Uri url;

  _Captured(this.url);
}

Future<Uri> _sentUrl(Request request) async {
  final client = HttpClient(
    config: HttpClientConfigImpl(uri: Uri.parse('https://discord.com/api/v10')),
  );
  client.interceptor.request.add((request) => throw _Captured(request.url));

  try {
    await client.get<Map<String, dynamic>>(request);
  } on _Captured catch (captured) {
    return captured.url;
  }
  throw StateError('the request was sent');
}

void main() {
  group('HttpClient query string', () {
    test('keeps the query string written in the endpoint', () async {
      final url = await _sentUrl(
        Request.json(endpoint: '/channels/1/messages?limit=10&before=42'),
      );

      expect(url.path, '/api/v10/channels/1/messages');
      expect(url.queryParameters, {'limit': '10', 'before': '42'});
    });

    test('keeps a key repeated in the endpoint', () async {
      final url = await _sentUrl(
        Request.json(
          endpoint: '/guilds/1/messages/search?author_id=1&author_id=2',
        ),
      );

      expect(url.queryParametersAll, {
        'author_id': ['1', '2'],
      });
    });

    test('merges queryParameters over the endpoint query', () async {
      final url = await _sentUrl(
        Request.json(
          endpoint: '/guilds/1/members?limit=10',
          queryParameters: {'limit': '1000', 'after': '7'},
        ),
      );

      expect(url.queryParameters, {'limit': '1000', 'after': '7'});
    });
  });
}
