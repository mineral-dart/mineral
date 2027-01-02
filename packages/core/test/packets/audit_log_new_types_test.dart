import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_audit_log_entry_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';

Map<String, dynamic> _payload(int actionType, [Map<String, Object>? options]) =>
    {
      'id': '444555666777888999',
      'guild_id': '123456789012345678',
      'target_id': '111222333444555666',
      'user_id': '987654321098765432',
      'action_type': actionType,
      'changes': <Map<String, dynamic>>[],
      'options': ?options,
    };

void main() {
  late FakeLogger logger;
  late GuildAuditLogEntryCreatePacket packet;

  setUp(() {
    logger = FakeLogger();
    final ctx = EntityContext(
      datastore: MockDataStore(),
      wss: FakeWebsocketOrchestrator(),
      logger: logger,
      runtimeState: RuntimeState(),
    );
    packet = GuildAuditLogEntryCreatePacket(logger: logger, ctx: ctx);
  });

  Future<AuditLog> receive(Map<String, dynamic> payload) async {
    Object? captured;
    void dispatch<T extends Object>({
      required Event event,
      required T payload,
      bool Function(String?)? constraint,
    }) {
      captured = payload;
    }

    await packet.listen(
      ShardMessage(
        type: 'GUILD_AUDIT_LOG_ENTRY_CREATE',
        opCode: .dispatch,
        sequence: 1,
        payload: payload,
      ),
      dispatch,
    );
    return (captured! as GuildAuditLogArgs).audit;
  }

  for (final type in [16, 33, 192, 193]) {
    test('action_type $type is dispatched with its own type', () async {
      expect((await receive(_payload(type))).type.value, type);
    });
  }

  for (final (kind, count, days) in <(String, Object, Object)>[
    ('texts', '12', '7'),
    ('numbers', 12, 7),
  ]) {
    test(
      'the counts of a bulk delete and a prune are read from $kind',
      () async {
        final bulkDelete = await receive(
          _payload(73, {'count': count}),
        ) as MessageBulkDeleteAuditLog;
        final prune = await receive(
          _payload(21, {'members_removed': count, 'delete_member_days': days}),
        ) as MemberPruneAuditLog;

        expect(bulkDelete.count, 12);
        expect(prune.membersRemoved, 12);
        expect(prune.deleteMemberDays, 7);
      },
    );
  }

  test('a prune without its options counts zero', () async {
    final prune = await receive(_payload(21)) as MemberPruneAuditLog;

    expect(prune.membersRemoved, 0);
    expect(prune.deleteMemberDays, 0);
  });
}
