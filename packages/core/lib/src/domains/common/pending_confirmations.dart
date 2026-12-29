import 'dart:async';

import 'package:mineral/src/api/common/components/custom_id_pattern.dart';
import 'package:mineral/src/api/common/snowflake.dart';

/// The click that answered a confirmation.
typedef ConfirmationClick = ({
  bool confirmed,
  Snowflake interactionId,
  String token,
});

/// The confirmations waiting for a click, by the interaction that asked them.
final class PendingConfirmations {
  static final _pattern = CustomIdPattern('mineral:confirm:{id}:{confirmed}');

  final Map<String, Completer<ConfirmationClick?>> _pending = {};

  /// The interactions that wait for a click, oldest first.
  Iterable<Snowflake> get waiting => _pending.keys.map(Snowflake.parse);

  String customId(Snowflake id, {required bool confirmed}) =>
      _pattern.build({'id': id, 'confirmed': confirmed});

  Future<ConfirmationClick?> open(Snowflake id) =>
      (_pending[id.value] = Completer()).future;

  void close(Snowflake id) => _pending.remove(id.value);

  /// Ends every wait without a click.
  void dispose() {
    for (final completer in _pending.values) {
      completer.complete();
    }
    _pending.clear();
  }

  /// Gives the click of [payload] to the confirmation that waits for it.
  /// Returns whether there was one.
  bool resolve(Map<String, dynamic> payload) {
    final customId = (payload['data'] as Map<String, dynamic>)['custom_id'];
    if (customId is! String || !_pattern.matches(customId)) {
      return false;
    }

    final params = _pattern.parse(customId);
    final completer = _pending.remove(params.require<String>('id'));
    completer?.complete((
      confirmed: params.require<bool>('confirmed'),
      interactionId: Snowflake.parse(payload['id']),
      token: payload['token'] as String,
    ));
    return completer != null;
  }
}
