import 'dart:io';

import 'package:test/test.dart';

const _listenersDir = 'lib/src/infrastructure/internals/packets/listeners';
const _packetListenerFile =
    'lib/src/infrastructure/internals/packets/packet_listener.dart';

final _classPattern = RegExp(r'final class (\w+) implements ListenablePacket');

List<String> _declaredPackets() {
  final names = <String>[];
  final files = Directory(_listenersDir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('_packet.dart'));

  for (final file in files) {
    for (final match in _classPattern.allMatches(file.readAsStringSync())) {
      names.add(match.group(1)!);
    }
  }

  return names..sort();
}

void main() {
  test('every packet class is subscribed in PacketListener.init', () {
    final declared = _declaredPackets();
    final source = File(_packetListenerFile).readAsStringSync();

    expect(declared, isNotEmpty);

    final unsubscribed = declared
        .where(
          (name) => !RegExp(r'subscribe\(\s*' + name + r'\(').hasMatch(source),
        )
        .toList();

    expect(
      unsubscribed,
      isEmpty,
      reason: 'Packet classes never passed to subscribe(): $unsubscribed',
    );
  });
}
