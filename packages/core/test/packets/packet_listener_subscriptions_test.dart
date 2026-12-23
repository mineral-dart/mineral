import 'dart:io';

import 'package:test/test.dart';

const _listenersDir = 'lib/src/infrastructure/internals/packets/listeners';
const _packetListenerFile =
    'lib/src/infrastructure/internals/packets/packet_listener.dart';

final _classPattern = RegExp(
  r'final class (\w+)\s+implements (ListenablePacket|EventPacket|CachedEventPacket)\b',
);
final _eventsPattern = RegExp(r'Set<Event> get events =>\s+const \{([^}]*)\}');
final _eventPattern = RegExp(r'Event\.(\w+)');
final _dispatchPattern = RegExp(r'event: Event\.(\w+)');

typedef _Packet = ({String name, String contract, String source});

List<_Packet> _declaredPackets() {
  final files = Directory(_listenersDir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('_packet.dart'));

  return [
    for (final file in files)
      for (final match in _classPattern.allMatches(file.readAsStringSync()))
        (
          name: match.group(1)!,
          contract: match.group(2)!,
          source: file.readAsStringSync(),
        ),
  ];
}

Set<String> _names(RegExp pattern, String source) => {
  for (final match in pattern.allMatches(source)) match.group(1)!,
};

void main() {
  final packets = _declaredPackets();

  test('every packet file declares a recognised packet class', () {
    final files = Directory(_listenersDir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('_packet.dart'));

    expect(packets, hasLength(files.length));
  });

  test('every packet class is subscribed in PacketListener.init', () {
    final source = File(_packetListenerFile).readAsStringSync();

    expect(packets, isNotEmpty);

    final unsubscribed = packets
        .map((packet) => packet.name)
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

  test('every event packet declares exactly the events it dispatches', () {
    final eventPackets = packets
        .where((packet) => packet.contract != 'ListenablePacket')
        .toList();

    expect(eventPackets, isNotEmpty);

    for (final packet in eventPackets) {
      final declared = _names(
        _eventPattern,
        _eventsPattern.firstMatch(packet.source)?.group(1) ?? '',
      );

      expect(
        declared,
        _names(_dispatchPattern, packet.source),
        reason: packet.name,
      );
    }
  });
}
