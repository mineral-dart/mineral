import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class AutomoderationActionExecutionPacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .autoModerationActionExecution;

  @override
  Set<Event> get events => const {.guildRuleExecution};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final guild = await _dataStore.guild.getOrFail(
      payload['guild_id'] as String,
    );
    final member = await _dataStore.member
        .get(payload['guild_id'] as String, payload['user_id'] as String)
        .orNotFound('member', payload['user_id'] as String);

    final triggerType = findInEnum(
      TriggerType.values,
      payload['rule_trigger_type'],
      orElse: TriggerType.unknown,
    );

    final action = Action(
      type: findInEnum(
        ActionType.values,
        (payload['action'] as Map<String, dynamic>)['type'],
        orElse: ActionType.unknown,
      ),
      metadata: Helper.createOrNull(
        field: payload['metadata'],
        fn: () => ActionMetadata.fromJson(
          payload['metadata'] as Map<String, dynamic>,
        ),
      ),
    );

    final ruleExecution = RuleExecution(
      ruleId: Snowflake.parse(payload['rule_id']),
      channelId: Snowflake.parse(payload['channel_id']),
      messageId: Snowflake.nullable(payload['message_id']),
      guild: guild,
      member: member,
      action: action,
      triggerType: triggerType,
      content: payload['content'] as String,
      matchedContent: payload['matched_content'] as String?,
      matchedKeyword: payload['matched_keyword'] as String?,
    );

    dispatch<GuildRuleExecutionArgs>(
      event: .guildRuleExecution,
      payload: (execution: ruleExecution),
    );
  }
}
