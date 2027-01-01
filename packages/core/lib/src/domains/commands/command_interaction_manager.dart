import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/bot/bot.dart';
import 'package:mineral/src/api/common/commands/command_context_type.dart';
import 'package:mineral/src/api/common/commands/command_kind.dart';
import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/domains/commands/command_builder.dart';
import 'package:mineral/src/domains/commands/command_failures.dart';
import 'package:mineral/src/domains/commands/command_interaction_dispatcher.dart';
import 'package:mineral/src/domains/commands/command_registration.dart';
import 'package:mineral/src/domains/commands/command_result.dart';
import 'package:mineral/src/domains/commands/command_validator.dart';
import 'package:mineral/src/domains/commands/contexts/autocomplete_context.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/utils/concurrency_limiter.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';
import 'package:mineral/src/domains/guards/run_guards.dart';
import 'package:mineral/src/infrastructure/io/exceptions/invalid_command_exception.dart';
import 'package:mineral/src/infrastructure/services/http/request.dart';
import 'package:mineral/src/infrastructure/services/http/response.dart';

abstract class CommandInteractionManagerContract {
  final List<CommandRegistration> commandsHandler = [];
  final List<CommandBuilder> commands = [];
  late InteractionDispatcherContract dispatcher;
  FutureOr<void> Function(CommandFailure failure)? onCommandError;

  Future<void> registerGlobal(Bot bot);

  Future<void> registerServer(Bot bot, Guild guild);

  void addCommand(CommandBuilder command);

  Future<void> handleAutocomplete(Map<String, dynamic> payload);
}

final class CommandInteractionManager
    implements CommandInteractionManagerContract {
  @override
  final List<CommandRegistration> commandsHandler = [];

  @override
  final List<CommandBuilder> commands = [];

  @override
  FutureOr<void> Function(CommandFailure failure)? onCommandError;

  @override
  late InteractionDispatcherContract dispatcher;

  DataStoreContract get _dataStore => _dataStoreRef;
  late final DataStoreContract _dataStoreRef;

  late final MarshallerContract _marshaller;

  final Map<String, String> _registeredGuildPayloads = {};

  /// Keeps the registration of many guilds from holding every slot of the
  /// global rate limit, so that the other requests of the bot are not delayed
  /// until the last guild is done.
  final ConcurrencyLimiter _guildRegistrations = ConcurrencyLimiter(25);

  CommandInteractionManager._();

  factory CommandInteractionManager({
    required DataStoreContract dataStore,
    required MarshallerContract marshaller,
    required EntityContext ctx,
  }) {
    final manager = CommandInteractionManager._()
      .._dataStoreRef = dataStore
      .._marshaller = marshaller;
    manager.dispatcher = CommandInteractionDispatcher(
      manager,
      marshaller: marshaller,
      dataStore: dataStore,
      ctx: ctx,
    );
    return manager;
  }

  @override
  void addCommand(CommandBuilder command) {
    validateCommand(command);

    if (commands.any((other) => _isSameCommand(other, command))) {
      throw InvalidCommandException(
        'Command "${command.name}" is already registered',
      );
    }

    final handlers = command.reduceHandlers();

    commands.add(command);
    final kind = commandKind(command.toJson());
    commandsHandler.addAll(
      handlers.map((handler) => handler.of(kind, command.context)),
    );
  }

  /// Discord keeps one command per name, type and scope.
  bool _isSameCommand(CommandBuilder a, CommandBuilder b) =>
      a.name == b.name &&
      a.context == b.context &&
      commandKind(a.toJson()) == commandKind(b.toJson());

  @override
  Future<void> handleAutocomplete(Map<String, dynamic> payload) async {
    final data = payload['data'] as Map<String, dynamic>?;
    if (data == null) {
      _marshaller.logger.warn('Autocomplete payload missing "data" field');
      return;
    }

    final rootName = data['name'] as String?;
    if (rootName == null) {
      _marshaller.logger.warn('Autocomplete payload missing command name');
      return;
    }

    final rawOptions = data['options'];
    if (rawOptions == null) {
      _marshaller.logger.warn('Autocomplete payload has no options');
      return;
    }

    final (path, options) = _leaf(rootName, _maps(rawOptions));
    final focused = options.firstWhereOrNull(
      (option) => option['focused'] == true,
    );
    if (focused == null) {
      _marshaller.logger.warn(
        'No focused option found in autocomplete payload',
      );
      return;
    }

    final optionName = focused['name'] as String;
    final otherOptions = {
      for (final option in options)
        if (option['focused'] != true && option.containsKey('value'))
          option['name'] as String: option['value'],
    };

    final registration = commandsHandler.match({
      ...data,
      'name': path,
    }, CommandKind.chatInput);
    final handler = registration?.declaredOptions
        .whereType<Option>()
        .firstWhereOrNull((option) => option.name == optionName)
        ?.onAutocomplete;
    if (registration == null || handler == null) {
      _marshaller.logger.warn(
        'No autocomplete handler for command "$path" option "$optionName"',
      );
      return;
    }

    try {
      final id = Snowflake.parse(payload['id'] as String);
      final token = payload['token'] as String;

      final refusal = await refusalOf(
        registration.guards,
        GuardedInteraction(
          registration.name,
          InteractionDetails(payload),
          isAutocomplete: true,
        ),
      );
      if (refusal != null) {
        await _dataStore.interaction.sendAutocompleteResult(id, token, []);
        return;
      }

      final ctx = await AutocompleteContext.fromMap(
        _marshaller,
        _dataStore,
        payload,
        name: optionName,
        value: '${focused['value'] ?? ''}',
        options: otherOptions,
      );

      final choices = await handler(ctx);
      // Discord allows max 25 choices.
      final capped = choices.length > 25 ? choices.take(25).toList() : choices;

      await _dataStore.interaction.sendAutocompleteResult(id, token, capped);
    } on Object catch (e, stackTrace) {
      _marshaller.logger.error(
        'Failed to autocomplete option "$optionName" of command "$path"',
      );
      await report(
        CommandFailure(
          commandName: path,
          optionName: optionName,
          error: e,
          stackTrace: stackTrace,
        ),
        _marshaller.logger,
      );
    }
  }

  /// Follows the sub-command groups and sub-commands of [options], down to the
  /// options the member fills.
  (String, List<Map<String, dynamic>>) _leaf(
    String path,
    List<Map<String, dynamic>> options,
  ) => switch (options) {
    [{'type': 1 || 2, 'name': final name, 'options': final nested}] => _leaf(
      '$path.$name',
      _maps(nested),
    ),
    _ => (path, options),
  };

  List<Map<String, dynamic>> _maps(Object? options) => options is Iterable
      ? options.whereType<Map<String, dynamic>>().toList()
      : const [];

  @override
  Future<void> registerGlobal(Bot bot) async {
    final List<CommandBuilder> globalCommands = _getContext(
      CommandContextType.global,
    );
    final payload = _serializeCommand(globalCommands);

    final req = Request.json(
      endpoint: '/applications/${bot.id}/commands',
      body: payload,
    );

    // Routed through the rate-limit bucket (not `_dataStore.client`
    // directly) so backoff and bucket accounting apply, and any non-success
    // status raises instead of completing as a silent success (#470).
    await _dataStore.requestBucket.put<dynamic>(
      req,
      onError: (response) =>
          _registrationFailure(response, scope: 'application ${bot.id}'),
    );
  }

  @override
  Future<void> registerServer(Bot bot, Guild guild) =>
      registerGuild(bot.id, guild.id);

  /// Registers the guild commands in a guild that is only known by its id.
  Future<void> registerGuild(Snowflake applicationId, Snowflake guildId) async {
    final List<CommandBuilder> guildCommands = _getContext(
      CommandContextType.guild,
    );

    if (guildCommands.isEmpty) {
      return;
    }

    final payload = _serializeCommand(guildCommands);
    final fingerprint = jsonEncode(payload);
    final guildKey = guildId.value;

    if (_registeredGuildPayloads[guildKey] == fingerprint) {
      return;
    }

    final req = Request.json(
      endpoint: '/applications/$applicationId/guilds/$guildId/commands',
      body: payload,
    );

    // This runs once per GUILD_CREATE, so a bot in N guilds
    // fires N PUTs at startup: routing through the bucket (instead of
    // `_dataStore.client` directly) throttles that burst, and any
    // non-success status (401/403/429/5xx — not just 400) raises instead of
    // completing as a silent success (#470).
    await _guildRegistrations.run(
      () => _dataStore.requestBucket.put<dynamic>(
        req,
        onError: (response) =>
            _registrationFailure(response, scope: 'guild $guildId'),
      ),
    );

    _registeredGuildPayloads[guildKey] = fingerprint;
  }

  /// Builds the exception raised when Discord rejects a command-registration
  /// PUT, whatever the status: 400 (invalid payload), 401 (bad token), 403
  /// (missing `applications.commands` scope), 429 (rate limited — bucket
  /// retry budget exhausted), or a 5xx. Discord's 400 responses carry a
  /// structured `errors` object; when present, the first nested `_errors`
  /// entry is surfaced verbatim for a precise diagnostic. Every other status
  /// falls back to the raw status, body and scope (application or guild) so
  /// the failure is never silent (#470).
  InvalidCommandException _registrationFailure(
    Response response, {
    required String scope,
  }) {
    final detail =
        _extractValidationDetail(response.body) ?? response.bodyString;

    return InvalidCommandException(
      'Command registration failed for $scope '
      '(status ${response.statusCode}): $detail',
    );
  }

  /// Extracts Discord's structured `{code, message}` validation detail from
  /// a 400 response body, if present. Returns `null` for any other shape
  /// (including every other error status) instead of throwing, so callers
  /// can fall back to the raw body.
  String? _extractValidationDetail(Object? body) {
    if (body is! Map) {
      return null;
    }

    final errors = body['errors'];
    if (errors is! Map) {
      return null;
    }

    final firstField = Map<String, dynamic>.from(errors).values.firstOrNull;
    if (firstField is! Map) {
      return null;
    }

    final nameField = firstField['name'];
    final nestedErrors = nameField is Map ? nameField['_errors'] : null;
    if (nestedErrors is! Iterable) {
      return null;
    }

    final first = nestedErrors.cast<dynamic>().firstOrNull;
    if (first is! Map) {
      return null;
    }

    return '${first['code']}: ${first['message']}';
  }

  List<CommandBuilder> _getContext(CommandContextType contextType) {
    return commands.where((command) => command.context == contextType).toList();
  }

  List<Map<String, dynamic>> _serializeCommand(List<CommandBuilder> commands) {
    return commands.map((command) => command.toJson()).toList();
  }
}
