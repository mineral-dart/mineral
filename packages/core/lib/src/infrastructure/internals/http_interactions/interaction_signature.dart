import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Checks that Discord sent a request.
final class InteractionSignature {
  static final _ed25519 = DartEd25519();

  final SimplePublicKey _publicKey;

  /// [publicKey] is the key of the application, in hexadecimal.
  InteractionSignature(String publicKey)
    : _publicKey = SimplePublicKey(
        _bytesOf(publicKey, 32) ??
            (throw FormatException('Invalid application key', publicKey)),
        type: KeyPairType.ed25519,
      );

  static bool isWellFormed(String signature) => _bytesOf(signature, 64) != null;

  /// Whether [signature] is the one of [timestamp] followed by [body].
  Future<bool> verify({
    required String signature,
    required String timestamp,
    required Uint8List body,
  }) async {
    final bytes = _bytesOf(signature, 64);
    if (bytes == null) {
      return false;
    }

    return _ed25519.verify([
      ...timestamp.codeUnits,
      ...body,
    ], signature: Signature(bytes, publicKey: _publicKey));
  }

  static Uint8List? _bytesOf(String hex, int length) {
    if (!RegExp('^[0-9a-fA-F]{${length * 2}}\$').hasMatch(hex)) {
      return null;
    }
    return Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }
}
