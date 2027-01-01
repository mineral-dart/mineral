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

  Map<String, dynamic> label(Map<String, dynamic> component) => {
    'id': 1,
    'type': 18,
    'component': {'id': 2, ...component},
  };

  test('a radio group reaches the handler as its selected String', () async {
    final data = await received([
      label({'type': 21, 'custom_id': 'size', 'value': 'large'}),
    ]);

    expect(errors, isEmpty);
    expect(data!['size'], 'large');
  });

  test('a radio group with no selection reaches the handler as null', () async {
    final data = await received([
      label({'type': 21, 'custom_id': 'size', 'value': null}),
    ]);

    expect(errors, isEmpty);
    expect(data!.containsKey('size'), isTrue);
    expect(data['size'], isNull);
  });

  test('a checkbox group reaches the handler as a List<String>', () async {
    final data = await received([
      label({
        'type': 22,
        'custom_id': 'tops',
        'values': ['c', 'h'],
      }),
    ]);

    expect(errors, isEmpty);
    expect(data!['tops'], isA<List<String>>());
    expect(data['tops'], ['c', 'h']);
  });

  test(
    'a checkbox group with no selection reaches the handler as []',
    () async {
      final data = await received([
        label({'type': 22, 'custom_id': 'tops', 'values': <String>[]}),
      ]);

      expect(errors, isEmpty);
      expect(data!['tops'], isA<List<String>>());
      expect(data['tops'], isEmpty);
    },
  );

  test('a checkbox reaches the handler as a bool', () async {
    final data = await received([
      label({'type': 23, 'custom_id': 'yes', 'value': true}),
      label({'type': 23, 'custom_id': 'no', 'value': false}),
    ]);

    expect(errors, isEmpty);
    expect(data!['yes'], isTrue);
    expect(data['no'], isFalse);
  });

  test('a color picker reaches the handler as a Color or null', () async {
    final data = await received([
      label({'type': 28, 'custom_id': 'accent', 'value': 0x00ff80}),
      label({'type': 28, 'custom_id': 'black', 'value': 0}),
      label({'type': 28, 'custom_id': 'none', 'value': null}),
    ]);

    expect(errors, isEmpty);
    expect((data!['accent'] as Color).toInt(), 0x00ff80);
    expect((data['black'] as Color).toInt(), 0);
    expect(data.containsKey('none'), isTrue);
    expect(data['none'], isNull);
  });

  test(
    'choice components mix with text inputs in a Map<String, dynamic>',
    () async {
      final data = await received([
        label({'type': 4, 'custom_id': 'name', 'value': 'bob'}),
        label({'type': 21, 'custom_id': 'size', 'value': 's'}),
        label({'type': 23, 'custom_id': 'ok', 'value': true}),
      ]);

      expect(errors, isEmpty);
      expect(data, {'name': 'bob', 'size': 's', 'ok': true});
    },
  );

  test(
    'a Map<String, String> handler does not run for non-string values',
    () async {
      Map<String, String>? typed;
      listener.listen(
        event: Event.privateModalSubmit,
        handle: (PrivateModalSubmitArgs<Map<String, String>> p) {
          typed = p.data;
        },
        customId: null,
      );

      await submit([
        label({'type': 23, 'custom_id': 'ok', 'value': true}),
      ]);

      expect(typed, isNull);
    },
  );
}
