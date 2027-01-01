import 'dart:convert';
import 'dart:io';

import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_server.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

final _signature = 'X-Signature-Ed25519: ${'00' * 64}';
const _timestamp = 'X-Signature-Timestamp: 1';

Future<InteractionServer> _open({
  Duration bodyTimeout = const Duration(milliseconds: 50),
}) async {
  final server = InteractionServer(
    signature: InteractionSignature('00' * 32),
    onInteraction: (_) => fail('nothing was signed'),
    logger: FakeLogger(),
    bodyTimeout: bodyTimeout,
  );
  await server.open(InternetAddress.loopbackIPv4, 0);
  addTearDown(server.close);
  return server;
}

Future<Socket> _send(InteractionServer server, String request) async {
  final socket = await Socket.connect('127.0.0.1', server.port);
  addTearDown(socket.destroy);
  socket.write(request);
  return socket;
}

void main() {
  for (final (name, method, length, status) in [
    ('gives up on a body that does not arrive', 'POST', 10, 408),
    ('refuses a body over 1 MiB unread', 'POST', 1024 * 1024 + 1, 413),
    ('refuses another method unread', 'PUT', 10, 405),
  ]) {
    test(name, () async {
      final server = await _open();
      final socket = await _send(
        server,
        '$method / HTTP/1.1\r\nHost: a\r\n$_signature\r\n$_timestamp\r\n'
        'Content-Length: $length\r\n\r\nabc',
      );

      final answer = await utf8.decodeStream(socket);
      expect(answer, startsWith('HTTP/1.1 $status'));
    });
  }

  for (final (name, headers) in [
    ('two signatures', [_signature, _signature, _timestamp]),
    ('two timestamps', [_signature, _timestamp, _timestamp]),
    ('no signature', [_timestamp]),
    ('no timestamp', [_signature]),
    ('a signature that is not one', ['X-Signature-Ed25519: zz', _timestamp]),
  ]) {
    test('refuses $name before the body, and hangs up', () async {
      final server = await _open(bodyTimeout: const Duration(minutes: 1));
      final socket = await _send(
        server,
        'POST / HTTP/1.1\r\nHost: a\r\n${headers.join('\r\n')}\r\n'
        'Content-Length: 1000\r\n\r\n',
      );

      final answer = await utf8
          .decodeStream(socket)
          .timeout(const Duration(seconds: 5));
      expect(answer, startsWith('HTTP/1.1 401'));
    });
  }

  test('drops the oldest of 257 requests that wait for their body', () async {
    final server = await _open(bodyTimeout: const Duration(minutes: 1));
    final request =
        'POST / HTTP/1.1\r\nHost: a\r\n$_signature\r\n$_timestamp\r\n'
        'Content-Length: 10\r\n\r\n';
    final answers = <(int, String)>[];
    for (var i = 0; i < 257; i++) {
      final socket = await _send(server, request);
      socket.listen((data) => answers.add((i, utf8.decode(data))));
    }

    await Future.doWhile(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return answers.isEmpty;
    }).timeout(const Duration(seconds: 5));
    expect(answers.single.$1, 0);
    expect(answers.single.$2, startsWith('HTTP/1.1 408'));
  });
}
