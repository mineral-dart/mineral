import 'package:http/http.dart' as http;

/// A file that can be sent several times.
///
/// `package:http` finalizes a file on its first send, so a request retried
/// after a 429 would otherwise fail.
final class ReplayableMultipartFile._(
  final http.MultipartFile Function() _create,
  http.MultipartFile file,
) extends http.MultipartFile {
  factory(http.MultipartFile Function() create) =>
      ReplayableMultipartFile._(create, create());

  this
    : super(
        file.field,
        const Stream.empty(),
        file.length,
        filename: file.filename,
        contentType: file.contentType,
      );

  @override
  http.ByteStream finalize() => _create().finalize();
}
