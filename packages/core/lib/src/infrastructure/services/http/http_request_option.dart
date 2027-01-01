import 'package:mineral/src/domains/services/http/http.dart';

abstract interface class HttpRequestOption {
  Set<Header> get headers;

  Map<String, String> get queryParameters;
}

final class HttpRequestOptionImpl({
  @override required final Set<Header> headers,
  @override final Map<String, String> queryParameters = const {},
}) implements HttpRequestOption;
