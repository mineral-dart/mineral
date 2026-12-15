import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/managers/message_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:test/test.dart';

import '../../../helpers/fake_logger.dart';
import '../../../helpers/fake_websocket_orchestrator.dart';

final class _RecordingMessagePart implements MessagePartContract {
  Object? channelId;
  Snowflake? around;
  Snowflake? before;
  Snowflake? after;
  int? limit;

  @override
  Future<Map<Snowflake, T>> fetch<T extends BaseMessage>(
    Object channelId, {
    Snowflake? around,
    Snowflake? before,
    Snowflake? after,
    int? limit,
  }) async {
    this.channelId = channelId;
    this.around = around;
    this.before = before;
    this.after = after;
    this.limit = limit;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore implements DataStoreContract {
  @override
  final MessagePartContract message;

  _FakeDataStore(this.message);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('MessageManager.fetch', () {
    late _RecordingMessagePart part;
    late MessageManager<Message> manager;

    setUp(() {
      part = _RecordingMessagePart();
      manager = MessageManager<Message>(
        Snowflake('10'),
        ctx: EntityContext(
          datastore: _FakeDataStore(part),
          wss: FakeWebsocketOrchestrator(),
          logger: FakeLogger(),
          runtimeState: RuntimeState(),
        ),
      );
    });

    test('forwards around, before, after and limit', () async {
      await manager.fetch(
        around: Snowflake('1'),
        before: Snowflake('2'),
        after: Snowflake('3'),
        limit: 25,
      );

      expect(part.channelId, equals('10'));
      expect(part.around, equals(Snowflake('1')));
      expect(part.before, equals(Snowflake('2')));
      expect(part.after, equals(Snowflake('3')));
      expect(part.limit, equals(25));
    });

    test('leaves the filters unset by default', () async {
      await manager.fetch();

      expect(part.around, isNull);
      expect(part.before, isNull);
      expect(part.after, isNull);
      expect(part.limit, isNull);
    });
  });
}
