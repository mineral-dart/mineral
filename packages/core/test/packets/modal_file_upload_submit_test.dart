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
  Map<String, dynamic>? resolved,
}) => {
  'id': '1100000000000000001',
  'application_id': '1100000000000000002',
  'type': InteractionType.modal.value,
  'context': context.value,
  'channel_id': '1100000000000000003',
  'data': {
    'custom_id': 'feedback',
    'components': components,
    if (resolved != null) 'resolved': resolved,
  },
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
    Map<String, dynamic>? resolved,
  }) async {
    await packet.listen(
      _msg(_payload(rows, context: context, resolved: resolved)),
      listener.dispatcher.dispatch,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<Map<String, dynamic>?> received(
    List<Map<String, dynamic>> rows, {
    Map<String, dynamic>? resolved,
  }) async {
    Map<String, dynamic>? data;
    listener.listen(
      event: Event.privateModalSubmit,
      handle: (PrivateModalSubmitArgs<Map<String, dynamic>> p) {
        data = p.data;
      },
      customId: null,
    );
    await submit(rows, resolved: resolved);
    return data;
  }

  Map<String, dynamic> label(Map<String, dynamic> component) => {
    'id': 1,
    'type': 18,
    'component': {'id': 2, ...component},
  };

  Map<String, dynamic> attachment(String id, String filename) => {
    'content_type': 'image/png',
    'ephemeral': true,
    'filename': filename,
    'height': 604,
    'id': id,
    'placeholder': '/PcBAoBQydvKesabEIoMsdg=',
    'placeholder_version': 1,
    'proxy_url':
        'https://media.discordapp.net/ephemeral-attachments/2/$id/$filename',
    'size': 241394,
    'url': 'https://cdn.discordapp.com/ephemeral-attachments/2/$id/$filename',
    'width': 2482,
  };

  test('a file upload reaches the handler as a List<Attachment>', () async {
    final data = await received(
      [
        label({
          'type': 19,
          'custom_id': 'file_upload',
          'values': ['111111111111111111', '111111111111111112'],
        }),
      ],
      resolved: {
        'attachments': {
          '111111111111111111': attachment('111111111111111111', 'bug.png'),
          '111111111111111112': attachment('111111111111111112', 'log.png'),
        },
      },
    );

    expect(errors, isEmpty);
    final files = data!['file_upload'] as List<Attachment>;
    expect(files.map((e) => e.filename), ['bug.png', 'log.png']);
    expect(files.first.id.value, '111111111111111111');
    expect(files.first.size, 241394);
    expect(files.first.contentType, 'image/png');
  });

  test('an empty file upload reaches the handler as []', () async {
    final data = await received([
      label({'type': 19, 'custom_id': 'file_upload', 'values': <String>[]}),
    ]);

    expect(errors, isEmpty);
    expect(data!['file_upload'], isA<List<Attachment>>());
    expect(data['file_upload'], isEmpty);
  });

  test('a file upload without values reaches the handler as []', () async {
    final data = await received([
      label({'type': 19, 'custom_id': 'file_upload'}),
    ]);

    expect(errors, isEmpty);
    expect(data!['file_upload'], isEmpty);
  });

  test('an id missing from resolved is skipped, not thrown', () async {
    final data = await received(
      [
        label({
          'type': 19,
          'custom_id': 'file_upload',
          'values': ['111111111111111111', '999999999999999999'],
        }),
      ],
      resolved: {
        'attachments': {
          '111111111111111111': attachment('111111111111111111', 'bug.png'),
        },
      },
    );

    expect(errors, isEmpty);
    final files = data!['file_upload'] as List<Attachment>;
    expect(files.map((e) => e.filename), ['bug.png']);
  });

  test('a file upload with no resolved data yields []', () async {
    final data = await received([
      label({
        'type': 19,
        'custom_id': 'file_upload',
        'values': ['111111111111111111'],
      }),
    ]);

    expect(errors, isEmpty);
    expect(data!['file_upload'], isEmpty);
  });

  test('a file upload mixes with text inputs', () async {
    final data = await received(
      [
        label({'type': 4, 'custom_id': 'name', 'value': 'bob'}),
        label({
          'type': 19,
          'custom_id': 'file_upload',
          'values': ['111111111111111111'],
        }),
      ],
      resolved: {
        'attachments': {
          '111111111111111111': attachment('111111111111111111', 'bug.png'),
        },
      },
    );

    expect(errors, isEmpty);
    expect(data!['name'], 'bob');
    expect(
      (data['file_upload'] as List<Attachment>).single.filename,
      'bug.png',
    );
  });
}
