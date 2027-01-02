import 'dart:async';

import 'package:mineral/api.dart'
    show Choice, CommandRegistrations, CustomIdPattern, Option;
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';

import '../data_store/seed_store.dart';
import '../handlers/listener.dart';
import '../kernel/packet_pipeline.dart';
import '../payloads/test_payloads.dart';
import '../recorders/bot_actions.dart';
import '../recorders/handler_error.dart';
import '../recorders/recorded_action.dart';
import 'interaction_payloads.dart';

/// Registry of test-friendly listeners, exposed via `bot.events`.
///
/// After the production packet pipeline has run, the simulator also routes
/// each synthetic event through this registry.
final class ListenerRegistry {
  final List<OnMemberJoinListener> _onMemberJoin = [];
  final Map<String, OnCommandListener> _onCommand = {};
  final Map<String, OnButtonListener> _onButton = {};
  final Map<String, OnModalSubmitListener> _onModalSubmit = {};

  void register(TestBotListener listener) {
    switch (listener) {
      case final OnMemberJoinListener l:
        _onMemberJoin.add(l);
      case final OnCommandListener l:
        _onCommand[l.command] = l;
      case final OnButtonListener l:
        _onButton[l.customId] = l;
      case final OnModalSubmitListener l:
        _onModalSubmit[l.customId] = l;
    }
  }

  Iterable<OnMemberJoinListener> memberJoinListeners() => _onMemberJoin;

  OnCommandListener? commandFor(String name) => _onCommand[name];

  OnButtonListener? buttonFor(String customId) =>
      _onButton[customId] ??
      _onButton.values
          .where((l) => CustomIdPattern(l.customId).matches(customId))
          .firstOrNull;

  OnModalSubmitListener? modalFor(String customId) =>
      _onModalSubmit[customId] ??
      _onModalSubmit.values
          .where((l) => CustomIdPattern(l.customId).matches(customId))
          .firstOrNull;
}

const String _defaultLocale = 'en-US';

typedef _Scene = ({TestChannel channel, TestMember? member});

/// Simulator — feeds raw gateway payloads through the production packet
/// pipeline, then invokes the registered lightweight listeners. Handler errors
/// are captured as [HandlerError]s.
final class Simulator(
  final ListenerRegistry _registry,
  final List<HandlerError> errors,
  final PacketPipeline _pipeline,
  final SeedStore _data,
  final CommandInteractionManagerContract _commands,
  final BotActions _actions,
) {
  final SimulationIds _ids = SimulationIds();
  late final InteractionPayloads _payloads = InteractionPayloads(_ids);
  final Map<String, TestChannel> _directChannels = {};

  Future<void> simulateGateway(String type, Map<String, dynamic> payload) =>
      _pipeline.send(type, payload);

  Future<void> simulateMemberJoin(TestMember member, TestGuild guild) async {
    _data.provide(guilds: [guild], members: [member]);

    await _pipeline.send('GUILD_MEMBER_ADD', member.toRawJson());

    for (final listener in _registry.memberJoinListeners()) {
      await _runEvent('guildMemberAdd', () => listener.handle(guild, member));
    }
  }

  Future<void> simulateCommand({
    required String name,
    required Map<String, Object?> options,
    required TestUser invokedBy,
    TestGuild? guild,
    TestChannel? channel,
    String locale = _defaultLocale,
    List<Map<String, dynamic>> entitlements = const [],
  }) async {
    final scene = _prepare(invokedBy, guild, channel);
    _seedOptionValues(options.values, guild);

    final payload = _payloads.command(
      path: name,
      options: options,
      user: invokedBy,
      channel: scene.channel,
      memberOf: (id) => guild == null ? null : _data.member(guild.id, id),
      guild: guild,
      member: scene.member,
      settings: _settings(scene, guild, locale, entitlements),
    );

    final listener = _registry.commandFor(name);
    final registered = _commands.commandsHandler.any((e) => e.name == name);
    if (!registered && listener == null) {
      final known = _commands.commandsHandler.map((e) => e.name).join(', ');
      throw StateError(
        'No handler for command "$name". '
        'Registered commands: ${known.isEmpty ? 'none' : known}.',
      );
    }

    await _pipeline.send('INTERACTION_CREATE', payload);

    if (listener == null) {
      return;
    }

    final invocation = CommandInvocation(
      command: name,
      options: options,
      invokedBy: invokedBy,
      guild: guild,
      interactionId: payload['id'] as String,
      token: payload['token'] as String,
    );
    await _runCommand(name, () => listener.handle(invocation));
  }

  Future<List<Choice>> simulateAutocomplete({
    required String name,
    required String option,
    required String typed,
    required Map<String, Object?> options,
    required TestUser invokedBy,
    TestGuild? guild,
    TestChannel? channel,
    String locale = _defaultLocale,
    List<Map<String, dynamic>> entitlements = const [],
  }) async {
    if (options.containsKey(option)) {
      throw ArgumentError.value(
        options,
        'options',
        '"$option" is the option being typed, give its text in typed:',
      );
    }

    final command = _commands.commandsHandler.match({'name': name}, .chatInput);
    final declared = command?.declaredOptions
        .whereType<Option>()
        .where((e) => e.name == option && e.onAutocomplete != null)
        .firstOrNull;
    if (declared == null) {
      throw StateError('No autocomplete for option "$option" of "$name".');
    }
    if (guild == null && command?.context == .guild) {
      throw StateError(
        'The command "$name" is only in guilds, pass in_: to use it.',
      );
    }

    final scene = _prepare(invokedBy, guild, channel);
    _seedOptionValues(options.values, guild);

    final payload = _payloads.command(
      path: name,
      options: options,
      user: invokedBy,
      channel: scene.channel,
      memberOf: (id) => guild == null ? null : _data.member(guild.id, id),
      guild: guild,
      member: scene.member,
      settings: _settings(scene, guild, locale, entitlements),
      focused: {
        'name': option,
        'type': declared.type.value,
        'value': typed,
        'focused': true,
      },
    );

    await _pipeline.send('INTERACTION_CREATE', payload);

    return [
      for (final answer in _actions.all.whereType<AutocompleteAnswer>())
        if (answer.interactionId == payload['id']) ...answer.choices,
    ];
  }

  Future<void> simulateButton({
    required String customId,
    required TestUser clickedBy,
    TestGuild? guild,
    TestChannel? channel,
    String locale = _defaultLocale,
    List<Map<String, dynamic>> entitlements = const [],
  }) async {
    final scene = _prepare(clickedBy, guild, channel);

    final payload = _payloads.button(
      customId: customId,
      user: clickedBy,
      channel: scene.channel,
      guild: guild,
      member: scene.member,
      settings: _settings(scene, guild, locale, entitlements),
    );

    final handled = await _pipeline.send('INTERACTION_CREATE', payload);

    final listener = _registry.buttonFor(customId);
    if (listener == null) {
      _requireHandled(handled, 'button', customId, guild);
      return;
    }

    final click = ButtonClick(
      customId: customId,
      clickedBy: clickedBy,
      guild: guild,
      interactionId: payload['id'] as String,
      token: payload['token'] as String,
    );
    await _runComponent(customId, () => listener.handle(click));
  }

  Future<void> simulateMessage({
    required String content,
    required TestUser from,
    TestGuild? guild,
    TestChannel? channel,
  }) async {
    final scene = _prepare(from, guild, channel);
    await _pipeline.send(
      'MESSAGE_CREATE',
      _payloads.message(
        content: content,
        user: from,
        channel: scene.channel,
        guild: guild,
        member: scene.member,
      ),
    );
  }

  Future<void> simulateSelect({
    required String customId,
    required TestUser selectedBy,
    required List<Object> values,
    TestGuild? guild,
    TestChannel? channel,
    String locale = _defaultLocale,
    List<Map<String, dynamic>> entitlements = const [],
  }) async {
    final scene = _prepare(selectedBy, guild, channel);
    _seedOptionValues(values, guild);

    final payload = _payloads.select(
      customId: customId,
      values: values,
      user: selectedBy,
      channel: scene.channel,
      memberOf: (id) => guild == null ? null : _data.member(guild.id, id),
      guild: guild,
      member: scene.member,
      settings: _settings(scene, guild, locale, entitlements),
    );

    final handled = await _pipeline.send('INTERACTION_CREATE', payload);
    _requireHandled(handled, 'select', customId, guild);
  }

  Future<void> simulateModalSubmit({
    required String customId,
    required Map<String, String> fields,
    required TestUser submittedBy,
    TestGuild? guild,
    TestChannel? channel,
    String locale = _defaultLocale,
    List<Map<String, dynamic>> entitlements = const [],
  }) async {
    final scene = _prepare(submittedBy, guild, channel);

    final payload = _payloads.modalSubmit(
      customId: customId,
      fields: fields,
      user: submittedBy,
      channel: scene.channel,
      guild: guild,
      member: scene.member,
      settings: _settings(scene, guild, locale, entitlements),
    );

    final handled = await _pipeline.send('INTERACTION_CREATE', payload);

    final listener = _registry.modalFor(customId);
    if (listener == null) {
      _requireHandled(handled, 'modal', customId, guild);
      return;
    }

    final submission = ModalSubmission(
      customId: customId,
      fields: fields,
      submittedBy: submittedBy,
      guild: guild,
      interactionId: payload['id'] as String,
      token: payload['token'] as String,
    );
    await _runComponent(customId, () => listener.handle(submission));
  }

  void _requireHandled(
    bool handled,
    String kind,
    String customId,
    TestGuild? guild,
  ) {
    if (handled) {
      return;
    }
    final place = guild == null
        ? 'in a DM (pass in_: to simulate it in a guild)'
        : 'in a guild (omit in_: to simulate it in a DM)';
    throw StateError('No handler for $kind "$customId" $place.');
  }

  _Scene _prepare(TestUser user, TestGuild? guild, TestChannel? channel) {
    _data.provide(users: [user]);

    if (guild == null) {
      final target = channel ?? _directChannelOf(user);
      _data.provide(channels: [target]);
      return (channel: target, member: null);
    }

    final member =
        _data.member(guild.id, user.id) ??
        TestMember(
          id: user.id,
          guildId: guild.id,
          user: user,
          roles: const [],
          nickname: null,
        );
    final target = channel ?? _defaultChannelOf(guild);
    _data.provide(guilds: [guild], members: [member], channels: [target]);
    return (channel: target, member: member);
  }

  TestChannel _defaultChannelOf(TestGuild guild) {
    final existing = _data
        .channelsOf(guild.id)
        .where((c) => c.type == 0)
        .firstOrNull;
    return existing ??
        TestChannel(
          id: _ids.next(),
          name: 'general',
          guildId: guild.id,
          type: 0,
        );
  }

  TestChannel _directChannelOf(TestUser user) {
    return _directChannels.putIfAbsent(
      user.id,
      () => TestChannel(
        id: _ids.next(),
        name: user.username,
        guildId: null,
        type: 1,
        recipients: [user],
      ),
    );
  }

  InteractionSettings _settings(
    _Scene scene,
    TestGuild? guild,
    String locale,
    List<Map<String, dynamic>> entitlements,
  ) {
    final member = scene.member;
    return InteractionSettings(
      locale: locale,
      entitlements: entitlements,
      permissions: guild == null || member == null
          ? '0'
          : _data.permissionsOf(guild, member).toString(),
    );
  }

  void _seedOptionValues(Iterable<Object?> values, TestGuild? guild) {
    for (final value in values) {
      switch (value) {
        case final TestMember member:
          _data.provide(members: [member]);
        case final TestUser user:
          _data.provide(users: [user]);
          if (guild != null && _data.member(guild.id, user.id) == null) {
            _data.provide(
              members: [
                TestMember(
                  id: user.id,
                  guildId: guild.id,
                  user: user,
                  roles: const [],
                  nickname: null,
                ),
              ],
            );
          }
        case final TestChannel channel:
          _data.provide(channels: [channel]);
        case final TestRole role:
          _data.provide(roles: [role]);
        default:
          break;
      }
    }
  }

  Future<void> _runEvent(
    String eventName,
    FutureOr<void> Function() body,
  ) async {
    try {
      await body();
    } on Object catch (e, st) {
      errors.add(HandlerError(error: e, stackTrace: st, eventName: eventName));
    }
  }

  Future<void> _runCommand(
    String commandName,
    FutureOr<void> Function() body,
  ) async {
    try {
      await body();
    } on Object catch (e, st) {
      errors.add(
        HandlerError(error: e, stackTrace: st, commandName: commandName),
      );
    }
  }

  Future<void> _runComponent(
    String customId,
    FutureOr<void> Function() body,
  ) async {
    try {
      await body();
    } on Object catch (e, st) {
      errors.add(HandlerError(error: e, stackTrace: st, customId: customId));
    }
  }
}

/// Helper used by example listeners to push synthetic interaction replies and
/// modal opens through the recording HTTP client.
final class TestInteractionResponder._() {
  static Future<void> reply({
    required String interactionId,
    required String token,
    required String content,
    bool ephemeral = false,
  }) async {
    final dataStore = ioc.resolve<DataStoreContract>();
    const isComponentV2 = 1 << 15;
    const isEphemeral = 1 << 6;
    final flags = isComponentV2 + (ephemeral ? isEphemeral : 0);
    final body = {
      'type': 4,
      'data': {
        'flags': flags,
        'components': [
          {'type': 10, 'content': content},
        ],
      },
    };
    final req = Request.json(
      endpoint: '/interactions/$interactionId/$token/callback',
      body: body,
    );
    await dataStore.client.post(req);
  }

  static Future<void> showModal({
    required String interactionId,
    required String token,
    required String customId,
    String? title,
  }) async {
    final dataStore = ioc.resolve<DataStoreContract>();
    final body = {
      'type': 9,
      'data': {'custom_id': customId, 'title': title},
    };
    final req = Request.json(
      endpoint: '/interactions/$interactionId/$token/callback',
      body: body,
    );
    await dataStore.client.post(req);
  }
}
