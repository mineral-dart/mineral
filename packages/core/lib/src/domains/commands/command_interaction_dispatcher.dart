import 'dart:async';

import 'package:collection/collection.dart';
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';
import 'package:mineral/src/domains/guards/run_guards.dart';
import 'package:mineral/src/infrastructure/internals/interactions/interaction.dart';

final class CommandInteractionDispatcher
    implements InteractionDispatcherContract {
  @override
  InteractionType get type => InteractionType.applicationCommand;

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;
  final EntityContext _ctx;
  final CommandInteractionManagerContract _interactionManager;

  CommandInteractionDispatcher(
    this._interactionManager, {
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
    required EntityContext ctx,
  }) : _marshaller = marshaller,
       _dataStore = dataStore,
       _ctx = ctx;

  @override
  Future<void> dispatch(Map<String, dynamic> data) async {
    await _handleCommand(data);
  }

  Future<void> _handleGroups(
    Map<String, dynamic> data,
    Map<String, dynamic> group,
  ) async {
    data['data']['options'] = group['options'];
    return _handleSubCommand(data, group);
  }

  Future<void> _handleSubCommand(
    Map<String, dynamic> data,
    Map<String, dynamic> option,
  ) async {
    data['data']['name'] = "${data['data']['name']}.${option['name']}";
    data['data']['options'] = option['options'];

    return _handleCommand(data);
  }

  Future<void> _handleCommand(Map<String, dynamic> data) async {
    final rawData = data['data'];
    if (rawData is! Map<String, dynamic>) {
      _marshaller.logger.warn(
        'Malformed interaction payload: data.data is not a Map',
      );
      return;
    }
    final dataData = rawData;

    final kind = CommandKind.of(dataData['type'] as int? ?? 1);
    if (kind == CommandKind.user || kind == CommandKind.message) {
      return _handleContextMenu(data, kind);
    }

    if (dataData['options'] != null) {
      for (final option in dataData['options'] as Iterable<dynamic>) {
        if (option is! Map<String, dynamic>) {
          _marshaller.logger.warn(
            'Unexpected option format: expected Map, got ${option.runtimeType}',
          );
          continue;
        }
        final opt = option;
        final type = CommandType.values.firstWhereOrNull(
          (e) => e.value == opt['type'],
        );

        if (type == null) {
          continue;
        }

        return switch (type) {
          CommandType.subCommand => await _handleSubCommand(data, opt),
          CommandType.subCommandGroup => await _handleGroups(data, opt),
          CommandType.unknown => null,
        };
      }
    }

    final registration = _interactionManager.commandsHandler.firstWhereOrNull(
      (reg) => reg.name == dataData['name'],
    );

    if (registration == null) {
      _marshaller.logger.warn(
        'Unknown command received: "${dataData['name']}"',
      );
      return;
    }

    await _run(
      registration,
      data,
      () => _runCommand(registration, data, dataData),
    );
  }

  Future<void> _runCommand(
    CommandRegistration registration,
    Map<String, dynamic> data,
    Map<String, dynamic> dataData,
  ) async {
    final guildId = Snowflake.nullable(data['guild_id'] as String?);
    final Future<CommandContext> context = switch (guildId) {
      String() => GuildCommandContext.fromMap(
        _marshaller,
        _dataStore,
        _ctx,
        data,
      ),
      _ => GlobalCommandContext.fromMap(_marshaller, _dataStore, _ctx, data),
    };

    final interaction = InteractionPayload(_marshaller, _dataStore, data);
    final Map<String, Future<Object?>> pendingValues = {};

    if (dataData['options'] != null) {
      for (final option in dataData['options'] as Iterable<dynamic>) {
        if (option is! Map<String, dynamic>) {
          _marshaller.logger.warn(
            'Unexpected option format: expected Map, got ${option.runtimeType}',
          );
          continue;
        }
        final opt = option;
        final type = CommandOptionType.values.firstWhereOrNull(
          (e) => e.value == opt['type'],
        );

        if (type == null) {
          _marshaller.logger.warn("Unknown option type: ${opt['type']}");
          continue;
        }

        pendingValues[opt['name'] as String] = _resolveOption(
          interaction,
          type,
          opt['value'],
          dataData['resolved'],
        );
      }
    }

    await Future.wait([context, ...pendingValues.values]);
    final commandContext = await context;
    final optionValues = <String, dynamic>{
      for (final MapEntry(:key, :value) in pendingValues.entries)
        key: await value,
    };

    for (final declared in registration.declaredOptions) {
      if (declared.isRequired && !optionValues.containsKey(declared.name)) {
        throw MissingPropertyException(
          'Command "${registration.name}" requires option "${declared.name}" '
          'but it was not provided in the payload',
        );
      }
    }

    await registration.handler(commandContext, CommandOptions(optionValues));
  }

  Future<Object?> _resolveOption(
    InteractionPayload interaction,
    CommandOptionType type,
    Object? value,
    Object? resolved,
  ) async {
    final guildId = interaction.guildId;
    return switch (type) {
      CommandOptionType.user
          when guildId != null &&
              !interaction.isResolvedOutsideGuild(value! as String) =>
        await interaction.resolveMember(guildId, value as String),
      CommandOptionType.user => await interaction.resolveUser(value! as String),
      CommandOptionType.channel => await _dataStore.channel.get(
        value! as String,
        false,
      ),
      CommandOptionType.role when guildId != null =>
        await interaction.resolveRole(guildId, value! as String),
      CommandOptionType.role => null,
      CommandOptionType.attachment => _resolveAttachment(resolved, value),
      _ => value,
    };
  }

  Object? _resolveAttachment(Object? resolved, Object? id) {
    final attachments = resolved is Map<String, dynamic>
        ? resolved['attachments']
        : null;
    final raw = attachments is Map<String, dynamic> ? attachments['$id'] : null;

    if (raw is! Map<String, dynamic>) {
      _marshaller.logger.warn(
        'Attachment option "$id" is missing from the resolved data',
      );
      return id;
    }

    return Attachment.fromJson(raw);
  }

  Future<void> _handleContextMenu(
    Map<String, dynamic> data,
    CommandKind kind,
  ) async {
    final dataData = data['data'] as Map<String, dynamic>;

    final registration = _interactionManager.commandsHandler.firstWhereOrNull(
      (reg) => reg.name == dataData['name'],
    );

    if (registration == null) {
      _marshaller.logger.warn(
        'Unknown ${kind.name} context command received: "${dataData['name']}"',
      );
      return;
    }

    await _run(registration, data, () async {
      final commandContext = await switch (kind) {
        CommandKind.user => UserCommandContext.fromMap(
          _marshaller,
          _dataStore,
          _ctx,
          data,
        ),
        CommandKind.message => MessageCommandContext.fromMap(
          _marshaller,
          _dataStore,
          _ctx,
          data,
        ),
        _ => throw StateError('unreachable'),
      };

      await registration.handler(commandContext, const CommandOptions({}));
    });
  }

  Future<void> _run(
    CommandRegistration registration,
    Map<String, dynamic> data,
    Future<void> Function() run,
  ) async {
    try {
      if (await _isAllowed(registration, data)) {
        await run();
      }
    } on Exception catch (e, stackTrace) {
      _report(registration, e, stackTrace);
      // ignore: avoid_catching_errors, crash-safety boundary for command handlers
    } on Error catch (e, stackTrace) {
      _report(registration, e, stackTrace);
    }
  }

  Future<bool> _isAllowed(
    CommandRegistration registration,
    Map<String, dynamic> data,
  ) async =>
      registration.guards.isEmpty ||
      await runGuards(
        registration.guards,
        GuardedInteraction(registration.name, InteractionDetails(data)),
        Interaction(
          data['token'] as String,
          Snowflake.parse(data['id']),
          datastore: _ctx.datastore,
          runtimeState: _ctx.runtimeState,
        ),
      );

  void _report(
    CommandRegistration registration,
    Object error,
    StackTrace stackTrace,
  ) {
    _marshaller.logger.error(
      'Failed to execute command handler "${registration.name}"',
    );
    _marshaller.logger.error('$error');
    _marshaller.logger.trace('$stackTrace');
    _interactionManager.onCommandError?.call(
      CommandFailure(
        commandName: registration.name,
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }
}
