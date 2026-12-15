import 'dart:async';

import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/event_bucket.dart';
import 'package:mineral/src/domains/events/event_dispatcher.dart';
import 'package:mineral/src/domains/events/event_listener.dart';
import 'package:mineral/src/domains/global_states/global_state_manager.dart';
import 'package:mineral/src/domains/providers/provider_manager.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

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

final class _RecordingListener implements EventListenerContract {
  final List<({Event event, String? customId})> registered = [];

  @override
  late Kernel kernel;

  @override
  EventDispatcherContract get dispatcher => EventDispatcher();

  @override
  void Function(Event event, Object error, StackTrace stackTrace)? onEventError;

  @override
  StreamSubscription listen<T extends Function>({
    required Event event,
    required T handle,
    required String? customId,
  }) {
    registered.add((event: event, customId: customId));
    return const Stream<Never>.empty().listen(null);
  }

  @override
  void unsubscribe(StreamSubscription subscription) {}

  @override
  void dispose() {}
}

void main() {
  group('PrivateBucket.buttonClick', () {
    test('forwards the customId to the event listener', () {
      final listener = _RecordingListener();
      final logger = FakeLogger();
      final kernel = Kernel(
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
      final bucket = EventBucket(kernel);

      bucket.private.buttonClick((ctx) {}, customId: 'confirm');
      bucket.private.buttonClick((ctx) {});

      expect(listener.registered, [
        (event: Event.privateButtonClick, customId: 'confirm'),
        (event: Event.privateButtonClick, customId: null),
      ]);
    });
  });
}
