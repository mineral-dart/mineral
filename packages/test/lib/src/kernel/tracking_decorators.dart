import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/common/kernel.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/components/component_failure.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/events/event.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/events/event_dispatcher.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/events/event_listener.dart';

import 'pending_tracker.dart';

final class TrackingInteractionDispatcher
    implements InteractionDispatcherContract {
  final InteractionDispatcherContract _inner;
  final PendingTracker _tracker;

  TrackingInteractionDispatcher(this._inner, this._tracker);

  @override
  InteractionType get type => _inner.type;

  @override
  Future<void> dispatch(Map<String, dynamic> data) {
    final future = _inner.dispatch(data);
    _tracker.track(future);
    return future;
  }
}

final class TrackingComponentManager
    implements InteractiveComponentManagerContract {
  final InteractiveComponentManagerContract _inner;
  final PendingTracker _tracker;

  TrackingComponentManager(this._inner, this._tracker);

  @override
  void Function(
    InteractiveComponent component,
    Object error,
    StackTrace stackTrace,
  )?
  get onComponentError => _inner.onComponentError;

  @override
  set onComponentError(
    void Function(
      InteractiveComponent component,
      Object error,
      StackTrace stackTrace,
    )?
    handler,
  ) {
    _inner.onComponentError = handler;
  }

  @override
  FutureOr<void> Function(ComponentFailure failure)? get onComponentFailure =>
      _inner.onComponentFailure;

  @override
  set onComponentFailure(
    FutureOr<void> Function(ComponentFailure failure)? handler,
  ) {
    _inner.onComponentFailure = handler;
  }

  @override
  void register(InteractiveComponent component) => _inner.register(component);

  @override
  Future<void> dispatch(String customId, List params) {
    if (_isRegistered(customId)) {
      _tracker.handlerCalls++;
    }
    final future = _inner.dispatch(customId, params);
    _tracker.track(future);
    return future;
  }

  bool _isRegistered(String customId) {
    try {
      _inner.get<InteractiveComponent>(customId);
      return true;
    } on InvalidComponentException {
      return false;
    }
  }

  @override
  T get<T extends InteractiveComponent>(String customId) =>
      _inner.get<T>(customId);
}

final class TrackingEventListener implements EventListenerContract {
  final EventListener _inner;
  final PendingTracker _tracker;

  TrackingEventListener(this._inner, this._tracker);

  @override
  Kernel get kernel => _inner.kernel;

  @override
  EventDispatcherContract get dispatcher => _inner.dispatcher;

  @override
  void Function(Event event, Object error, StackTrace stackTrace)?
  get onEventError => _inner.onEventError;

  @override
  set onEventError(
    void Function(Event event, Object error, StackTrace stackTrace)? handler,
  ) {
    _inner.onEventError = handler;
  }

  @override
  StreamSubscription listen<T extends Function>({
    required Event event,
    required T handle,
    required String? customId,
  }) {
    Object? tracked(Object? payload) {
      _tracker.handlerCalls++;
      final result = (handle as Function)(payload) as Object?;
      if (result is Future<Object?>) {
        _tracker.track(result);
      }
      return result;
    }

    return _inner.listen<Object? Function(Object?)>(
      event: event,
      handle: tracked,
      customId: customId,
    );
  }

  @override
  void unsubscribe(StreamSubscription subscription) =>
      _inner.unsubscribe(subscription);

  @override
  void dispose() => _inner.dispose();
}
