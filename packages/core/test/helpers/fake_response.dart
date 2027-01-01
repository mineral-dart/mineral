import 'package:mineral/src/domains/services/http/http.dart';
import 'package:mineral/src/infrastructure/services/http/response.dart';

/// A configurable [Response] for use in tests.
final class FakeResponse<T>(
  @override final int statusCode,
  @override final T body, {
  @override final String bodyString = '',
  @override final String method = 'GET',
  @override final Set<Header> headers = const {},
  Uri? uri,
}) implements Response<T> {
  @override
  final Uri uri = uri ?? Uri.parse('https://discord.com/api/v10/test');

  @override
  final String? reasonPhrase = null;

  /// Convenience: a successful 200 response with an empty JSON body.
  static FakeResponse<Map<String, dynamic>> ok([
    Map<String, dynamic> body = const {},
  ]) => FakeResponse(200, body, bodyString: '{}');

  /// Convenience: a 500 response.
  static FakeResponse<Map<String, dynamic>> guildError() =>
      FakeResponse(500, const {}, bodyString: 'Internal Guild Error');
}
