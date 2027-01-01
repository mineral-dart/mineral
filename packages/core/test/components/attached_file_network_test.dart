import 'dart:async';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;

  Future<void> serve(
    Future<void> Function(HttpResponse response) handler,
  ) async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        try {
          await handler(request.response);
        } on Object {
          return;
        }
      });
  }

  String url() => 'http://127.0.0.1:${server.port}/file.bin';

  tearDown(() async => server.close(force: true));

  group('AttachedFile.fromNetwork', () {
    test('downloads the body', () async {
      await serve((response) async {
        response.add([1, 2, 3]);
        await response.close();
      });

      final file = await AttachedFile.fromNetwork(url(), 'file.bin');

      expect(file.item.bytes, equals([1, 2, 3]));
    });

    test('refuses a declared length over maxBytes', () async {
      await serve((response) async {
        response
          ..contentLength = 100
          ..add(List.filled(100, 0));
        await response.close();
      });

      expect(
        AttachedFile.fromNetwork(url(), 'file.bin', maxBytes: 10),
        throwsA(isA<HttpException>()),
      );
    });

    test('stops a chunked stream once maxBytes is passed', () async {
      await serve((response) async {
        response.headers.chunkedTransferEncoding = true;
        for (var i = 0; i < 1000; i++) {
          response.add(List.filled(1024, 0));
          await response.flush();
        }
        await response.close();
      });

      expect(
        AttachedFile.fromNetwork(url(), 'file.bin', maxBytes: 4096),
        throwsA(isA<HttpException>()),
      );
    });

    test('throws an HttpStatusException on a non-2xx answer', () async {
      await serve((response) async {
        response.statusCode = 404;
        await response.close();
      });

      expect(
        AttachedFile.fromNetwork(url(), 'file.bin'),
        throwsA(
          isA<HttpStatusException>().having(
            (error) => error.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });

    test('does not read the body of a non-2xx answer', () async {
      final release = Completer<void>();
      addTearDown(release.complete);
      await serve((response) async {
        response
          ..statusCode = 500
          ..headers.chunkedTransferEncoding = true
          ..add([1]);
        await response.flush();
        await release.future;
      });

      await expectLater(
        AttachedFile.fromNetwork(
          url(),
          'file.bin',
          timeout: const Duration(seconds: 5),
        ),
        throwsA(isA<HttpStatusException>()),
      );
    });

    test('times out when the body stalls', () async {
      final release = Completer<void>();
      await serve((response) async {
        response.headers.chunkedTransferEncoding = true;
        response.add([1]);
        await response.flush();
        await release.future;
      });

      await expectLater(
        AttachedFile.fromNetwork(
          url(),
          'file.bin',
          timeout: const Duration(milliseconds: 200),
        ),
        throwsA(isA<TimeoutException>()),
      );
      release.complete();
    });
  });

  group('AttachedFile.fromMediaItem', () {
    test('downloads the body', () async {
      await serve((response) async {
        response.add([9]);
        await response.close();
      });

      final file = await AttachedFile.fromMediaItem(
        MediaItem.fromNetwork(url()),
      );

      expect(file.item.bytes, equals([9]));
    });

    test('refuses a declared length over maxBytes', () async {
      await serve((response) async {
        response
          ..contentLength = 100
          ..add(List.filled(100, 0));
        await response.close();
      });

      expect(
        AttachedFile.fromMediaItem(MediaItem.fromNetwork(url()), maxBytes: 10),
        throwsA(isA<HttpException>()),
      );
    });

    test('throws on a non-2xx answer', () async {
      await serve((response) async {
        response.statusCode = 500;
        await response.close();
      });

      expect(
        AttachedFile.fromMediaItem(MediaItem.fromNetwork(url())),
        throwsA(isA<HttpStatusException>()),
      );
    });
  });
}
