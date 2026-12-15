import 'dart:async';

import 'package:mineral/api.dart' hide InteractionContextType;
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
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
  InteractionContextType context = InteractionContextType.botPrivate,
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

Map<String, dynamic> _text(String id, String value) => {
  'component': {'custom_id': id, 'value': value},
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
    InteractionContextType context = InteractionContextType.botPrivate,
  }) async {
    await packet.listen(
      _msg(_payload(rows, context: context)),
      listener.dispatcher.dispatch,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  for (final context in [
    InteractionContextType.botPrivate,
    InteractionContextType.privateChannel,
  ]) {
    test('a submit outside a guild (context ${context.name}) reaches '
        'privateModalSubmit with the submitting user', () async {
      PrivateModalContext? received;
      listener.listen(
        event: Event.privateModalSubmit,
        handle: (PrivateModalSubmitArgs<Map<String, String>> p) {
          received = p.ctx;
        },
        customId: null,
      );

      await submit([_text('subject', 'hi')], context: context);

      expect(errors, isEmpty);
      expect(received?.customId, 'feedback');
      expect(received?.user.id.value, '1100000000000000004');
      expect(received?.user.username, 'someuser');
      expect(components.calls, hasLength(1));
    });
  }

  test('runs a Map<String, String> handler', () async {
    Map<String, String>? received;
    listener.listen(
      event: Event.privateModalSubmit,
      handle: (PrivateModalSubmitArgs<Map<String, String>> p) {
        received = p.data;
      },
      customId: null,
    );

    await submit([_text('subject', 'hi'), _text('body', 'there')]);

    expect(errors, isEmpty);
    expect(received, {'subject': 'hi', 'body': 'there'});
  });

  test('runs a Map<String, dynamic> handler', () async {
    Map<String, dynamic>? received;
    listener.listen(
      event: Event.privateModalSubmit,
      handle: (PrivateModalSubmitArgs<Map<String, dynamic>> p) {
        received = p.data;
      },
      customId: null,
    );

    await submit([_text('subject', 'hi'), _text('body', 'there')]);

    expect(errors, isEmpty);
    expect(received, {'subject': 'hi', 'body': 'there'});
  });

  test('keeps non-string values for Map<String, dynamic> handlers', () async {
    Map<String, dynamic>? received;
    listener.listen(
      event: Event.privateModalSubmit,
      handle: (PrivateModalSubmitArgs<Map<String, dynamic>> p) {
        received = p.data;
      },
      customId: null,
    );

    await submit([
      _text('subject', 'hi'),
      {
        'component': {
          'custom_id': 'choice',
          'values': ['a', 'b'],
        },
      },
    ]);

    expect(errors, isEmpty);
    expect(received!['choice'], ['a', 'b']);
  });
}
