import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/components/component_failure.dart';
import 'package:mineral/src/domains/guards/run_guards.dart';

abstract interface class InteractiveComponentService {
  /// The component registered with [customId], or else the first one
  /// registered with a [CustomIdPattern] that matches it.
  T get<T extends InteractiveComponent>(String customId);
}

abstract interface class InteractiveComponentManagerContract
    implements InteractiveComponentService {
  void Function(
    InteractiveComponent component,
    Object error,
    StackTrace stackTrace,
  )?
  onComponentError;

  /// Called when the handler of an interactive component throws, after
  /// [onComponentError]. [ComponentFailure.interaction] answers the member.
  FutureOr<void> Function(ComponentFailure failure)? onComponentFailure;

  void register(InteractiveComponent component);

  /// Calls the component that [get] finds for [customId], if there is one.
  Future<void> dispatch(String customId, List params);
}

final class InteractiveComponentManager
    implements InteractiveComponentManagerContract {
  final Map<String, InteractiveComponent> _components = {};
  final Map<String, CustomIdPattern> _patterns = {};
  final Map<InteractiveComponent, List<Guard>> _guards = Map.identity();

  @override
  void Function(
    InteractiveComponent component,
    Object error,
    StackTrace stackTrace,
  )?
  onComponentError;

  @override
  FutureOr<void> Function(ComponentFailure failure)? onComponentFailure;

  final LoggerContract _logger;

  InteractiveComponentManager({required LoggerContract logger})
    : _logger = logger;

  @override
  void register(InteractiveComponent component) {
    final pattern = CustomIdPattern(component.customId);
    _guards.remove(_components[pattern.pattern]);
    _components[pattern.pattern] = component;
    if (component case final Guarded guarded) {
      _guards[component] = List.unmodifiable(guarded.guards);
    }
    if (pattern.parameters.isNotEmpty) {
      _patterns[pattern.pattern] = pattern;
    }
  }

  InteractiveComponent? _find(String customId) {
    if (_components[customId] case final InteractiveComponent component) {
      return component;
    }
    final pattern = _patterns.values
        .where((pattern) => pattern.matches(customId))
        .firstOrNull;
    return _components[pattern?.pattern];
  }

  @override
  Future<void> dispatch(String customId, List params) async {
    final component = _find(customId);
    if (component == null) {
      _logger.trace('No component is registered for "$customId"');
      return;
    }

    try {
      if (!await _isAllowed(component, params)) {
        return;
      }

      switch (component) {
        case final InteractiveButton button when params.isNotEmpty:
          await button.handle(params[0] as ButtonContext);
        case final InteractiveModal modal when params.length >= 2:
          await modal.handle(params[0] as ModalContext, params[1]);
        case final InteractiveSelectMenu select when params.length >= 2:
          await select.handle(params[0] as SelectContext, params[1]);
        default:
          return;
      }
    } on Object catch (e, stackTrace) {
      _logger
        ..error('Failed to dispatch component "$customId": $e')
        ..trace('$stackTrace');
      await _report(component, params, e, stackTrace);
    }
  }

  Future<void> _report(
    InteractiveComponent component,
    List params,
    Object error,
    StackTrace stackTrace,
  ) async {
    try {
      onComponentError?.call(component, error, stackTrace);
    } on Object catch (e, trace) {
      _logger
        ..error('onComponentError failed for "${component.customId}": $e')
        ..trace('$trace');
    }

    final hook = onComponentFailure;
    if (hook == null || params.isEmpty || params.first is! ComponentContext) {
      return;
    }

    try {
      await hook(
        ComponentFailure(
          component: component,
          error: error,
          stackTrace: stackTrace,
          interaction: (params.first as ComponentContext).interaction,
        ),
      );
    } on Object catch (e, trace) {
      _logger
        ..error('onComponentFailure failed for "${component.customId}": $e')
        ..trace('$trace');
    }
  }

  Future<bool> _isAllowed(InteractiveComponent component, List params) async {
    final guards = _guards[component];
    if (guards == null || params.isEmpty) {
      return true;
    }

    final context = params.first as ComponentContextBase;
    return runGuards(
      guards,
      GuardedInteraction(context.customId, context.details),
      context.interaction,
    );
  }

  @override
  T get<T extends InteractiveComponent>(String customId) =>
      (_find(customId) ??
              (throw InvalidComponentException(
                'Component "$customId" not found',
              )))
          as T;
}
