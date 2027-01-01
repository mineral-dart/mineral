import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/client/client_builder.dart';
import 'package:mineral/src/domains/components/component_failure.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';

final class _FailingButton implements InteractiveButton {
  @override
  String get customId => 'fail';

  @override
  Future<void> handle(ButtonContext ctx) async => throw StateError('button');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _ButtonContext implements ButtonContext {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _Interaction implements InteractionContract {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _AnswerableButtonContext implements ButtonContext {
  @override
  final InteractionContract interaction = _Interaction();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Env _env() {
  final root = Directory.systemTemp.createTempSync('client_hooks_test');
  addTearDown(() => root.deleteSync(recursive: true));
  File('${root.path}/.env').writeAsStringSync(
    'TOKEN=token\n'
    'INTENT=0\n'
    'LOG_LEVEL=INFO\n'
    'DISCORD_REST_API_VERSION=10\n'
    'DISCORD_WS_VERSION=10\n',
  );
  return Env()..defineOf(AppEnv.new, root: root, includeDartEnv: false);
}

void main() {
  late AppComposition app;
  late Client client;

  setUp(() {
    app = composeApp(env: _env(), logger: FakeLogger());
    client = Client(
      app.kernel,
      rest: app.dataStore,
      commandManager: app.appState.commandManager,
    );
  });

  test('onEventError receives the error of an event handler', () async {
    final errors = <(Event, Object)>[];
    client
      ..onEventError = ((event, error, _) => errors.add((event, error)))
      ..events.ready((_) => throw StateError('event'));

    app.kernel.eventListener.dispatcher.dispatch<Object>(
      event: Event.ready,
      payload: 'not a bot',
    );
    await pumpEventQueue();

    expect(errors.single.$1, Event.ready);
  });

  test('onComponentFailure gives the interaction to answer', () async {
    final failures = <ComponentFailure>[];
    client
      ..onComponentFailure = failures.add
      ..register<_FailingButton>(_FailingButton.new);
    final ctx = _AnswerableButtonContext();

    await app.kernel.interactiveComponent.dispatch('fail', [ctx]);

    expect(failures.single.component.customId, 'fail');
    expect(failures.single.interaction, same(ctx.interaction));
  });

  test('onComponentError receives the error of a component', () async {
    final errors = <(String, Object)>[];
    client
      ..onComponentError = ((component, error, _) =>
          errors.add((component.customId, error)))
      ..register<_FailingButton>(_FailingButton.new);

    await app.kernel.interactiveComponent.dispatch('fail', [_ButtonContext()]);

    expect(errors.single.$1, 'fail');
    expect(errors.single.$2, isA<StateError>());
  });

  test('onFatalError receives the fatal gateway error', () {
    final errors = <FatalGatewayException>[];
    client.onFatalError = errors.add;

    app.wss.onFatalError?.call(FatalGatewayException('Invalid token', 4004));

    expect(errors.single.code, 4004);
  });
}
