import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/mineral_testing.dart';

import '../data_store/test_data_store_facade.dart';
import '../payloads/test_payloads.dart';
import '../recorders/bot_actions.dart';
import '../recorders/handler_error.dart';
import '../simulators/registries.dart';
import 'test_bot_events.dart';
import 'test_kernel.dart';

/// In-memory Mineral bot for integration tests.
///
/// `TestBot` boots a [TestKernel] (no WebSocket, no HTTP) running the real
/// Mineral packet pipeline, and exposes the real [Client], simulators and
/// recorders. Simulators feed raw gateway payloads to the production packets,
/// so commands, events and components registered through [client] run
/// unchanged. The recording HTTP client lives at the bottom of the stack, so
/// any handler that calls into the IoC-resolved `DataStoreContract` (sending
/// messages, banning members, assigning roles) shows up under `bot.actions`.
final class TestBot._(
  final TestKernel _kernel,

  /// Real Mineral client on the in-memory kernel; register commands, events
  /// and components on it exactly as in production.
  final Client client,

  /// Mineral's slash command registry — accepts real `CommandBuilder`s from
  /// the bot under test for completeness, but most testing happens through
  /// the framework-friendly [BotEvents] façade.
  final CommandInteractionManagerContract commands,

  /// Mineral's component registry (buttons, modals, select menus).
  final InteractiveComponentManagerContract components,

  /// Test-friendly event/listener registry — `bot.events.register(...)`.
  final BotEvents events,

  /// In-memory data store for assertions and seeding.
  final TestDataStoreFacade dataStore,

  /// Mutable backing store for [errors] — populated by simulators.
  final List<HandlerError> _errors,
  final Simulator _simulator,
) {
  /// Captured logger, useful for asserting on log output.
  FakeLogger get logger => _kernel.logger;

  /// Aggregated, human-readable view of every recorded side-effect.
  BotActions get actions => _kernel.actions;

  /// Errors raised by command/event/component handlers.
  ///
  /// Reading it marks the errors collected so far as read. [dispose] throws
  /// [UnreadHandlerErrors] for the errors that were never read.
  List<HandlerError> get errors {
    _read = _errors.length;
    return List.unmodifiable(_errors);
  }

  int _read = 0;

  /// Boots the kernel and resolves the manager contracts.
  ///
  /// [intents] is the bitfield of `Intent` the bot is configured with, every
  /// intent by default. A simulated gateway event whose intent is missing
  /// throws a [StateError] instead of reaching the handlers.
  static Future<TestBot> create({int? intents}) async {
    final kernel = TestKernel.boot(intents: intents ?? Intent.all);
    final registry = ListenerRegistry();
    final simulator = Simulator(
      registry,
      kernel.errors,
      kernel.pipeline,
      kernel.seeds,
      kernel.container.resolve<CommandInteractionManagerContract>(),
      kernel.actions,
    );

    return TestBot._(
      kernel,
      kernel.client,
      kernel.container.resolve<CommandInteractionManagerContract>(),
      kernel.container.resolve<InteractiveComponentManagerContract>(),
      BotEvents(registry),
      kernel.dataStore,
      kernel.errors,
      simulator,
    );
  }

  /// Dispatches a raw gateway payload (`t` = [type], `d` = [payload]) through
  /// the production packet pipeline and waits until every handler it
  /// triggered has finished.
  ///
  /// Throws [StateError] if a packet listener fails before reaching a handler.
  Future<void> simulateGateway(String type, Map<String, dynamic> payload) =>
      _simulator.simulateGateway(type, payload);

  // -------- simulators --------

  Future<void> simulateMemberJoin({
    required TestMember member,
    required TestGuild guild,
  }) => _simulator.simulateMemberJoin(member, guild);

  /// Runs the slash command [name], `mod.ban` for a sub-command.
  ///
  /// Throws a [StateError] when no handler and no lightweight listener takes it.
  Future<void> simulateCommand(
    String name, {
    required TestUser invokedBy,
    Map<String, Object?> options = const {},
    TestGuild? in_,
    TestChannel? channel,
    String locale = 'en-US',
    List<Map<String, dynamic>> entitlements = const [],
  }) => _simulator.simulateCommand(
    name: name,
    options: options,
    invokedBy: invokedBy,
    guild: in_,
    channel: channel,
    locale: locale,
    entitlements: entitlements,
  );

  /// Types [typed] in the [option] of the slash command [name], and returns the
  /// choices the bot proposes.
  ///
  /// ```dart
  /// final choices = await bot.simulateAutocomplete('city',
  ///     option: 'name', typed: 'par', invokedBy: user, in_: guild);
  /// ```
  /// [options] are the other options, already filled in. The list is empty when
  /// a guard refuses the member, or when the handler throws: see [errors].
  ///
  /// Throws a [StateError] when that option has no `onAutocomplete`.
  Future<List<Choice>> simulateAutocomplete(
    String name, {
    required String option,
    required TestUser invokedBy,
    String typed = '',
    Map<String, Object?> options = const {},
    TestGuild? in_,
    TestChannel? channel,
    String locale = 'en-US',
    List<Map<String, dynamic>> entitlements = const [],
  }) => _simulator.simulateAutocomplete(
    name: name,
    option: option,
    typed: typed,
    options: options,
    invokedBy: invokedBy,
    guild: in_,
    channel: channel,
    locale: locale,
    entitlements: entitlements,
  );

  /// Clicks the button [customId].
  ///
  /// Throws a [StateError] when no handler and no lightweight listener takes it.
  Future<void> simulateButton(
    String customId, {
    required TestUser clickedBy,
    TestGuild? in_,
    TestChannel? channel,
    String locale = 'en-US',
    List<Map<String, dynamic>> entitlements = const [],
  }) => _simulator.simulateButton(
    customId: customId,
    clickedBy: clickedBy,
    guild: in_,
    channel: channel,
    locale: locale,
    entitlements: entitlements,
  );

  /// Sends a message, as [from] would write it in [channel].
  ///
  /// It calls the handlers of the message events, and answers a handler that
  /// waits with `ctx.waitForMessage`:
  /// ```dart
  /// await bot.simulateCommand('setup', invokedBy: user, in_: guild);
  /// await bot.simulateMessage('My event', from: user, in_: guild);
  /// ```
  Future<void> simulateMessage(
    String content, {
    required TestUser from,
    TestGuild? in_,
    TestChannel? channel,
  }) => _simulator.simulateMessage(
    content: content,
    from: from,
    guild: in_,
    channel: channel,
  );

  /// Picks [values] in the select menu [customId].
  ///
  /// [values] are all strings (text menu), all users or members, all roles or
  /// all channels; the component type and the resolved data follow from them.
  /// An empty or mixed list throws an [ArgumentError].
  ///
  /// Throws a [StateError] when no handler takes it.
  Future<void> simulateSelect(
    String customId, {
    required TestUser selectedBy,
    required List<Object> values,
    TestGuild? in_,
    TestChannel? channel,
    String locale = 'en-US',
    List<Map<String, dynamic>> entitlements = const [],
  }) => _simulator.simulateSelect(
    customId: customId,
    selectedBy: selectedBy,
    values: values,
    guild: in_,
    channel: channel,
    locale: locale,
    entitlements: entitlements,
  );

  /// Submits the modal [customId].
  ///
  /// Throws a [StateError] when no handler and no lightweight listener takes it.
  Future<void> simulateModalSubmit(
    String customId, {
    required TestUser submittedBy,
    Map<String, String> fields = const {},
    TestGuild? in_,
    TestChannel? channel,
    String locale = 'en-US',
    List<Map<String, dynamic>> entitlements = const [],
  }) => _simulator.simulateModalSubmit(
    customId: customId,
    fields: fields,
    submittedBy: submittedBy,
    guild: in_,
    channel: channel,
    locale: locale,
    entitlements: entitlements,
  );

  /// Clicks a button of the question a handler asks with
  /// `interaction.confirm`, the oldest one when there are several.
  ///
  /// ```dart
  /// await bot.simulateCommand('ban', invokedBy: user);
  /// await bot.simulateConfirmation(confirmed: true);
  /// ```
  /// Throws a [StateError] when no handler asks a question.
  Future<void> simulateConfirmation({required bool confirmed}) async {
    final confirmations = _kernel.confirmations;
    for (var turn = 0; confirmations.waiting.isEmpty; turn++) {
      if (turn == 100) {
        throw StateError('No handler waits for a confirmation.');
      }
      await Future<void>.delayed(.zero);
    }

    final id = confirmations.waiting.first;
    confirmations.resolve({
      'id': id.value,
      'token': 'confirmation',
      'data': {'custom_id': confirmations.customId(id, confirmed: confirmed)},
    });
    await _kernel.settle();
  }

  /// Tears down the kernel and restores the previous global IoC container.
  ///
  /// Throws [UnreadHandlerErrors], once everything is released, when a handler
  /// error was never read through [errors]. The errors raised by the teardown
  /// itself are ignored.
  Future<void> dispose() async {
    final unread = _errors.sublist(_read);
    _read = _errors.length;
    await _kernel.dispose();
    if (unread.isNotEmpty) {
      throw UnreadHandlerErrors(unread);
    }
  }
}
