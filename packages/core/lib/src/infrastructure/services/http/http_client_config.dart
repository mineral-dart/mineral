import 'package:mineral/services.dart';

abstract interface class HttpClientConfig {
  Uri get uri;

  Set<Header> get headers;

  Duration get requestTimeout;
}

final class HttpClientConfigImpl({
  @override required final Uri uri,
  Set<Header>? headers,
  @override final Duration requestTimeout = const Duration(seconds: 30),
}) implements HttpClientConfig {
  @override
  final Set<Header> headers = headers ?? {};
}
