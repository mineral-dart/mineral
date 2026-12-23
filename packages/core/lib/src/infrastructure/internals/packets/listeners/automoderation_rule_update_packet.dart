import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class AutoModerationRuleUpdatePacket
    implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.autoModerationRuleUpdate;

  @override
  Set<Event> get events => const {Event.guildRuleUpdate};

  final MarshallerContract _marshaller;

  AutoModerationRuleUpdatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final (before: rawBeforeRule, after: rawAfterRule) = change;
    final before = await Helper.createOrNullAsync<AutoModerationRule>(
      field: rawBeforeRule,
      fn: () async =>
          await _marshaller.serializers.rules.serialize(rawBeforeRule!),
    );

    final after = await _marshaller.serializers.rules.serialize(rawAfterRule);

    dispatch<GuildRuleUpdateArgs>(
      event: Event.guildRuleUpdate,
      payload: (before: before, after: after),
    );
  }
}
