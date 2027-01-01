import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class AutomoderationRuleDeletePacket({
  required final MarshallerContract _marshaller,
}) implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.autoModerationRuleDelete;

  @override
  Set<Event> get events => const {Event.guildRuleDelete};

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> rawRule,
    DispatchEvent dispatch,
  ) async {
    final rule = await _marshaller.serializers.rules.serialize(rawRule);

    dispatch<GuildRuleDeleteArgs>(
      event: Event.guildRuleDelete,
      payload: (rule: rule),
    );
  }
}
