import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_server.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

void main() {
  for (final (name, method, length, status) in [
    ('gives up on a body that does not arrive', 'POST', 10, 408),
    ('refuses a body over 1 MiB unread', 'POST', 1024 * 1024 + 1, 413),
    ('refuses another method unread', 'PUT', 10, 405),
  ]) {
    test(name, () async {
      final server = InteractionServer(
        signature: InteractionSignature('00' * 32),
        onInteraction: (_) => fail('nothing was signed'),
        logger: FakeLogger(),
        bodyTimeout: const Duration(milliseconds: 50),
      );
      await server.open(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);

      final socket = await Socket.connect('127.0.0.1', server.port);
      addTearDown(socket.destroy);
      socket.write(
        '$method / HTTP/1.1\r\nHost: a\r\nContent-Length: $length\r\n\r\nabc',
      );

      final answer = await utf8.decodeStream(socket);
      expect(answer, startsWith('HTTP/1.1 $status'));
    });
  }
}
