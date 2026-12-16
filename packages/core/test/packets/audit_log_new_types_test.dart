import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/guild_audit_log_entry_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';

Map<String, dynamic> _payload(int actionType) => {
  'id': '444555666777888999',
  'guild_id': '123456789012345678',
  'target_id': '111222333444555666',
  'user_id': '987654321098765432',
  'action_type': actionType,
  'changes': <Map<String, dynamic>>[],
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

  for (final type in [16, 33, 192, 193]) {
    test('action_type $type is dispatched with its own type', () async {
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
          opCode: OpCode.dispatch,
          sequence: 1,
          payload: _payload(type),
        ),
        dispatch,
      );

      expect(captured, isA<GuildAuditLogArgs>());
      expect((captured! as GuildAuditLogArgs).audit.type.value, type);
    });
  }
}
