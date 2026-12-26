import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mineral/api.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/attachment.dart';
import 'package:mineral/src/infrastructure/internals/datastore/request_bucket.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

void main() {
  test('a message with a file is sent again after a 429', () async {
    final bodies = <String>[];
    final transport = MockClient((request) async {
      bodies.add(latin1.decode(request.bodyBytes));
      return bodies.length == 1
          ? http.Response(
              '{"retry_after": 0, "global": false}',
              429,
              request: request,
            )
          : http.Response('{"id": "1"}', 200, request: request);
    });

    final client = http.runWithClient(
      () => HttpClient(
        config: HttpClientConfigImpl(
          uri: Uri.parse('https://discord.com/api/v10'),
        ),
      ),
      () => transport,
    );

    final builder = MessageBuilder()
      ..addFile(
        AttachedFile(
          MediaItem.fromNetwork('attachment://hello.txt')
            ..bytes = Uint8List.fromList(utf8.encode('file content')),
        ),
      );
    final (components, files) = makeAttachmentFromBuilder(builder);

    final result = await RequestBucket(client, logger: FakeLogger())
        .post<Map<String, dynamic>>(
          Request.formData(
            endpoint: '/channels/1/messages',
            body: {'components': components},
            files: files,
          ),
        );

    expect(result, {'id': '1'});
    expect(bodies, hasLength(2));
    expect(
      bodies,
      everyElement(
        allOf(contains('file content'), contains('filename="hello.txt"')),
      ),
    );
  });
}
