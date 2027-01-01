import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/components/component_failure.dart';
import 'package:mineral/src/domains/events/event_listener.dart';
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
import 'package:mineral/src/domains/providers/provider_manager.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/modal_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';

final class _HttpConfig implements HttpClientConfig {
  @override
  final Uri uri = Uri.parse('https://discord.com/api/v10');
  @override
  final Set<Header> headers = {};
  @override
  final Duration requestTimeout = const Duration(seconds: 30);
}

final class _HttpClient implements HttpClientContract {
  @override
  final HttpClientConfig config = _HttpConfig();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _RecordingComponents
    implements InteractiveComponentManagerContract {
  final List<List> calls = [];

  @override
  void Function(
    InteractiveComponent component,
    Object error,
    StackTrace stackTrace,
  )?
  onComponentError;

  @override
  FutureOr<void> Function(ComponentFailure failure)? onComponentFailure;

  @override
  void register(InteractiveComponent component) {}

  @override
  Future<void> dispatch(String customId, List params) async {
    calls.add(params);
  }

  @override
  T get<T extends InteractiveComponent>(String customId) =>
      throw UnimplementedError();
}

Map<String, dynamic> _payload(
  List<Map<String, dynamic>> components, {
  InteractionContextType context = InteractionContextType.botDm,
}) => {
  'id': '1100000000000000001',
  'application_id': '1100000000000000002',
  'type': InteractionType.modal.value,
  'context': context.value,
  'channel_id': '1100000000000000003',
  'data': {'custom_id': 'feedback', 'components': components},
  'token': 'interaction-token',
  'version': 1,
  'user': {
    'id': '1100000000000000004',
    'username': 'someuser',
    'discriminator': '0',
    'global_name': 'Some User',
    'avatar': null,
    'public_flags': 0,
  },
};

ShardMessage<dynamic> _msg(Map<String, dynamic> payload) => ShardMessage(
  type: 'INTERACTION_CREATE',
  opCode: OpCode.dispatch,
  sequence: 1,
  payload: payload,
);

void main() {
  late EventListener listener;
  late ModalInteractionCreatePacket packet;
  late _RecordingComponents components;
  late List<Object> errors;

  setUp(() {
    final logger = FakeLogger();
    listener = EventListener();
    listener.kernel = Kernel(
      logger: logger,
      httpClient: _HttpClient(),
      packetListener: MockPacketListener(),
      eventListener: listener,
      providerManager: ProviderManager(logger: logger),
      globalState: GlobalStateManager(),
      interactiveComponent: MockInteractiveComponentManager(),
      wss: FakeWebsocketOrchestrator(),
      runtimeState: RuntimeState(),
    );
    errors = [];
    listener.onEventError = (event, error, stackTrace) => errors.add(error);
    components = _RecordingComponents();
    packet = ModalInteractionCreatePacket(
      logger: logger,
      marshaller: FakeMarshaller(),
      dataStore: fakeEntityContext().datastore,
      interactiveComponent: components,
      entityContext: fakeEntityContext(),
    );
  });

  tearDown(() => listener.dispose());

  Future<void> submit(
    List<Map<String, dynamic>> rows, {
    InteractionContextType context = InteractionContextType.botDm,
  }) async {
    await packet.listen(
      _msg(_payload(rows, context: context)),
      listener.dispatcher.dispatch,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<Map<String, dynamic>?> received(
    List<Map<String, dynamic>> rows,
  ) async {
    Map<String, dynamic>? data;
    listener.listen(
      event: Event.privateModalSubmit,
      handle: (PrivateModalSubmitArgs<Map<String, dynamic>> p) {
        data = p.data;
      },
      customId: null,
    );
    await submit(rows);
    return data;
  }

  Map<String, dynamic> select(int type, String id, {List<String>? values}) => {
    'id': 1,
    'type': 18,
    'component': {
      'id': 2,
      'type': type,
      'custom_id': id,
      if (values != null) 'values': values,
    },
  };

  final kinds = <String, ({int type, String id})>{
    'string': (type: 3, id: 'choice'),
    'user': (type: 5, id: 'user_select'),
    'role': (type: 6, id: 'role_select'),
    'mentionable': (type: 7, id: 'mentionable_select'),
    'channel': (type: 8, id: 'channel_select'),
  };

  for (final entry in kinds.entries) {
    test('an optional ${entry.key} select left empty (values []) reaches the '
        'handler as an empty list', () async {
      final data = await received([
        select(entry.value.type, entry.value.id, values: []),
      ]);

      expect(errors, isEmpty);
      expect(data![entry.value.id], isEmpty);
      expect(data[entry.value.id], isA<List>());
    });

    test('an optional ${entry.key} select left empty (no values key) reaches '
        'the handler as an empty list', () async {
      final data = await received([select(entry.value.type, entry.value.id)]);

      expect(errors, isEmpty);
      expect(data![entry.value.id], isA<List>());
      expect(data[entry.value.id], isEmpty);
    });
  }

  test('the type of the select wins over its custom id', () async {
    final data = await received([
      select(3, 'user_select', values: ['a']),
    ]);

    expect(errors, isEmpty);
    expect(data!['user_select'], ['a']);
  });

  test('a role select outside a guild resolves to no role', () async {
    final data = await received([
      select(6, 'pick', values: ['1']),
    ]);

    expect(errors, isEmpty);
    expect(data!['pick'], isEmpty);
  });

  test('a role select found by its custom id outside a guild resolves to '
      'no role', () async {
    final data = await received([
      {
        'component': {
          'custom_id': 'role_select',
          'values': ['1'],
        },
      },
    ]);

    expect(errors, isEmpty);
    expect(data!['role_select'], isEmpty);
  });
}
