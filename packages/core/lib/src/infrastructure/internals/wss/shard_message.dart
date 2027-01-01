import 'package:collection/collection.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';

final class ShardMessage<T>({
  @override required final String? type,
  @override required final OpCode opCode,
  @override required final int? sequence,
  @override required final T payload,
}) implements ShardMessageContract<T, OpCode> {
  factory of(Map<String, dynamic> message) {
    final opCode =
        OpCode.values.firstWhereOrNull(
          (element) => element.value == message['op'],
        ) ??
        OpCode.unknown;

    return ShardMessage(
      type: message['t'] as String?,
      opCode: opCode,
      sequence: message['s'] as int?,
      payload: message['d'] as T,
    );
  }

  @override
  Object serialize() {
    return {'t': type, 'op': opCode.value, 's': sequence, 'd': payload};
  }
}
