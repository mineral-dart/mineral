import 'dart:typed_data';

import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';
import 'package:test/test.dart';

/// The vectors of RFC 8032, section 7.1.
const _vectors = [
  (
    key: '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c',
    signature:
        '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da'
        '085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00',
    timestamp: 'r',
    body: <int>[],
  ),
  (
    key: 'fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025',
    signature:
        '6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac'
        '18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a',
    timestamp: '',
    body: [0xaf, 0x82],
  ),
];

void main() {
  for (final (index, vector) in _vectors.indexed) {
    test(
      'accepts the RFC 8032 vector ${index + 1} and nothing near it',
      () async {
        final signature = InteractionSignature(vector.key);
        Future<bool> verify({String? hex, List<int>? body}) => signature.verify(
          signature: hex ?? vector.signature,
          timestamp: vector.timestamp,
          body: Uint8List.fromList(body ?? vector.body),
        );

        expect(await verify(), isTrue);
        expect(await verify(hex: vector.signature.toUpperCase()), isTrue);
        expect(await verify(body: [...vector.body, 0]), isFalse);
        expect(
          await verify(hex: vector.signature.replaceRange(0, 1, '0')),
          isFalse,
        );
        expect(
          await InteractionSignature(_vectors[1 - index].key).verify(
            signature: vector.signature,
            timestamp: vector.timestamp,
            body: Uint8List.fromList(vector.body),
          ),
          isFalse,
        );
      },
    );
  }

  test('refuses a signature that is not 64 bytes in hexadecimal', () async {
    final signature = InteractionSignature(_vectors.first.key);
    for (final hex in ['', 'zz' * 64, 'ab' * 63, 'ab' * 65, '${'ab' * 64}\n']) {
      expect(
        await signature.verify(
          signature: hex,
          timestamp: 'r',
          body: Uint8List(0),
        ),
        isFalse,
        reason: hex,
      );
    }
  });

  test('refuses a key that is not 32 bytes in hexadecimal', () {
    expect(() => InteractionSignature('abc'), throwsFormatException);
  });
}
