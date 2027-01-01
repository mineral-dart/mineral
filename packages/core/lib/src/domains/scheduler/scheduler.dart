import 'dart:async';
import 'dart:convert';

import 'package:mineral/src/domains/scheduler/scheduled_task.dart';
import 'package:mineral/src/domains/services/logger/logger_contract.dart';
import 'package:mineral/src/domains/services/wss/shard_plan.dart';
import 'package:mineral/src/domains/storage/storage_contract.dart';
import 'package:uuid/uuid.dart';

final class _Job {
  final String name;
  final FutureOr<void> Function() run;
  final DateTime Function(DateTime now) next;
  DateTime target;
  Timer? timer;
  bool busy = false;

  _Job(this.name, this.run, this.next, this.target);
}

/// Runs tasks later, and again after a restart when they are persisted.
///
/// Persisted tasks ([at], [after]) are delivered at least once: a task is only
/// deleted once its handler has finished. A handler that throws runs again
/// after 1, 5, 15 and 60 minutes, then the task is dropped. Recurring jobs
/// ([every], [daily]) are not persisted.
///
/// The tasks only survive a restart when the bot has a storage on disk: see
/// `ClientBuilder.setStorage`.
///
/// When the shards of the bot run in several processes, a persisted task runs in
/// the process that created it, and a recurring job in the one of shard 0.
final class Scheduler {
  static const Duration _maxArm = Duration(hours: 24);
  static const List<Duration> _retryDelays = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(minutes: 60),
  ];
  static const String _prefix = 'scheduler/';

  final StorageContract _storage;
  final LoggerContract _logger;
  final DateTime Function() _now;
  final Timer Function(Duration delay, void Function() run) _createTimer;
  final Duration _shutdownGrace;
  final ShardPlan? _shardPlan;
  final Uuid _uuid = const Uuid();

  final Map<String, FutureOr<void> Function(ScheduledTask task)> _handlers = {};
  final Map<String, ScheduledTask> _tasks = {};
  final Set<ScheduledTask> _inFlight = Set.identity();
  final Set<Future<void>> _active = {};
  final List<_Job> _jobs = [];

  Timer? _timer;
  Future<void>? _starting;
  bool _started = false;
  bool _disposed = false;

  /// Called on every failed run of a persisted task.
  void Function(ScheduledTask task, Object error, StackTrace stackTrace)?
  onTaskError;

  Scheduler({
    required StorageContract storage,
    required LoggerContract logger,
    DateTime Function() now = DateTime.now,
    Timer Function(Duration delay, void Function() run) createTimer = Timer.new,
    Duration shutdownGrace = const Duration(seconds: 5),
    ShardPlan? shardPlan,
  }) : _storage = storage,
       _logger = logger,
       _now = now,
       _createTimer = createTimer,
       _shutdownGrace = shutdownGrace,
       _shardPlan = shardPlan;

  bool get _isSplit => _shardPlan?.isSplit ?? false;

  /// Registers the code that runs the tasks called [name].
  void handle(String name, FutureOr<void> Function(ScheduledTask task) run) {
    if (_handlers.containsKey(name)) {
      throw ArgumentError.value(name, 'name', 'A handler already exists');
    }

    _handlers[name] = run;
    _rearm();
  }

  /// Persists a task for [name] to run at [date]. A date in the past runs as
  /// soon as possible. A task with the same [id] is replaced.
  ///
  /// [data] only holds JSON values: keep the id of a member, not the member.
  Future<ScheduledTask> at(
    DateTime date,
    String name, {
    Map<String, dynamic> data = const {},
    String? id,
  }) async {
    if (!_handlers.containsKey(name)) {
      throw ArgumentError.value(name, 'name', 'No handler for this task');
    }

    final task = ScheduledTask(
      id: id ?? _uuid.v4(),
      name: name,
      runAt: date,
      data: data,
      shard: _shardPlan?.ids.first,
    );

    _tasks[task.id] = task;
    try {
      await _storage.write(_key(task.id), task.toJson());
    } on Object {
      if (identical(_tasks[task.id], task)) {
        _tasks.remove(task.id);
      }
      rethrow;
    }

    _rearm();
    return task;
  }

  /// Persists a task for [name] to run once [delay] has passed. See [at].
  Future<ScheduledTask> after(
    Duration delay,
    String name, {
    Map<String, dynamic> data = const {},
    String? id,
  }) {
    return at(_now().add(delay), name, data: data, id: id);
  }

  /// Drops a task. Returns whether a task with this [id] existed.
  Future<bool> cancel(String id) async {
    var existed = _tasks.remove(id) != null;
    if (!existed && (!_started || _isSplit)) {
      existed = await _storage.read(_key(id)) != null;
    }

    await _storage.delete(_key(id));
    _rearm();
    return existed;
  }

  /// Tasks waiting to run, the nearest first, including the ones that other
  /// processes of the bot run.
  Future<List<ScheduledTask>> pending({String? name}) async {
    if (!_started) {
      await _loadPersisted();
    }

    return (_isSplit ? await _readPersisted() : _tasks.values)
        .where((task) => name == null || task.name == name)
        .toList()
      ..sort((a, b) => a.runAt.compareTo(b.runAt));
  }

  /// Runs [run] every [interval], the first time after one interval. A tick
  /// is skipped while the previous run is not finished. Not persisted.
  ///
  /// When the shards of the bot run in several processes, the job runs in the
  /// one of shard 0, or in each one with [everyProcess].
  void every(
    Duration interval,
    FutureOr<void> Function() run, {
    required String name,
    bool everyProcess = false,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }

    _addJob(name, run, (now) => now.add(interval), everyProcess: everyProcess);
  }

  /// Runs [run] every day at [hour]:[minute], local time. Not persisted. See
  /// [every] for [everyProcess].
  void daily({
    required int hour,
    required FutureOr<void> Function() run,
    required String name,
    int minute = 0,
    bool everyProcess = false,
  }) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');

    _addJob(
      name,
      run,
      (now) => _nextDaily(now.toLocal(), hour, minute),
      everyProcess: everyProcess,
    );
  }

  /// Loads the persisted tasks, runs the overdue ones and arms the timers.
  Future<void> start() => _starting ??= _start();

  /// Stops the timers and waits up to the grace period for the running
  /// handlers. Persisted tasks stay in the storage.
  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final job in _jobs) {
      job.timer?.cancel();
      job.timer = null;
    }

    if (_active.isNotEmpty) {
      await Future.wait(_active.toList())
          .then((_) {})
          .timeout(
            _shutdownGrace,
            onTimeout: () {
              _logger.warn('Scheduler stopped with tasks still running');
            },
          );
    }
  }

  Future<void> _start() async {
    await _loadPersisted();
    _started = true;

    _warnMissingHandlers();
    _jobs.forEach(_armJob);
    _tick();
  }

  Future<void> _loadPersisted() async {
    for (final task in await _readPersisted()) {
      if (_shardPlan?.owns(task.shard ?? 0) ?? true) {
        _tasks.putIfAbsent(task.id, () => task);
      }
    }
  }

  Future<List<ScheduledTask>> _readPersisted() async {
    final stored = await _storage.readAll(_prefix);

    final tasks = <ScheduledTask>[];
    for (final entry in stored.entries) {
      try {
        tasks.add(ScheduledTask.fromJson(entry.value));
      } on Object catch (error) {
        _logger.error('Unreadable scheduled task ${entry.key}: $error');
      }
    }
    return tasks;
  }

  /// Whether no other process cancelled or replaced [task]. A storage that does
  /// not answer counts as yes: a task runs at least once.
  Future<bool> _isStored(ScheduledTask task) async {
    try {
      final stored = await _storage.read(_key(task.id));
      return stored != null && jsonEncode(stored) == jsonEncode(task.toJson());
    } on Object catch (error) {
      _logger.warn('Scheduled task ${task.id} could not be checked: $error');
      return true;
    }
  }

  void _warnMissingHandlers() {
    for (final task in _tasks.values) {
      if (!_handlers.containsKey(task.name)) {
        _logger.warn(
          'Scheduled task ${task.id} waits for a handler named "${task.name}"',
        );
      }
    }
  }

  String _key(String id) => '$_prefix$id';

  bool _runnable(ScheduledTask task) =>
      _handlers.containsKey(task.name) && !_inFlight.contains(task);

  void _tick() {
    if (!_started || _disposed) {
      return;
    }

    final now = _now();
    final due = _tasks.values
        .where((task) => _runnable(task) && !task.runAt.isAfter(now))
        .toList();

    for (final task in due) {
      _launch(task);
    }
    _rearm();
  }

  void _rearm() {
    _timer?.cancel();
    _timer = null;
    if (!_started || _disposed) {
      return;
    }

    final waiting = _tasks.values.where(_runnable);
    if (waiting.isEmpty) {
      return;
    }

    final nearest = waiting
        .map((task) => task.runAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    _timer = _createTimer(_delayUntil(nearest), _tick);
  }

  Duration _delayUntil(DateTime target) {
    final delay = target.difference(_now());
    if (delay.isNegative) {
      return Duration.zero;
    }
    return delay > _maxArm ? _maxArm : delay;
  }

  void _launch(ScheduledTask task) {
    _inFlight.add(task);
    final running = _execute(task);
    _active.add(running);
    unawaited(running.whenComplete(() => _active.remove(running)));
  }

  Future<void> _execute(ScheduledTask task) async {
    if (_isSplit && !await _isStored(task)) {
      _inFlight.remove(task);
      if (_isCurrent(task)) {
        _tasks.remove(task.id);
      }
      _rearm();
      return;
    }

    Object? error;
    StackTrace? stackTrace;

    try {
      await _handlers[task.name]!(task);
    } on Object catch (e, s) {
      error = e;
      stackTrace = s;
    }

    try {
      if (error == null) {
        await _finish(task);
      } else {
        await _fail(task, error, stackTrace!);
      }
    } on Object catch (e) {
      _logger.error('Could not update scheduled task ${task.id}: $e');
    } finally {
      _inFlight.remove(task);
    }
    _rearm();
  }

  Future<void> _finish(ScheduledTask task) async {
    if (_isCurrent(task)) {
      _tasks.remove(task.id);
      if (!_isSplit || await _isStored(task) && !_tasks.containsKey(task.id)) {
        await _storage.delete(_key(task.id));
      }
    }
  }

  Future<void> _fail(
    ScheduledTask task,
    Object error,
    StackTrace stackTrace,
  ) async {
    _notify(task, error, stackTrace);
    if (!_isCurrent(task)) {
      return;
    }
    if (_isSplit && !await _isStored(task)) {
      if (_isCurrent(task)) {
        _tasks.remove(task.id);
      }
      return;
    }

    final attempts = task.attempts + 1;
    if (attempts > _retryDelays.length) {
      _logger.error(
        'Scheduled task ${task.id} "${task.name}" failed $attempts times and '
        'was dropped: $error',
      );
      _tasks.remove(task.id);
      await _storage.delete(_key(task.id));
      return;
    }

    final retry = task.copyWith(
      attempts: attempts,
      runAt: _now().add(_retryDelays[attempts - 1]),
    );
    _tasks[task.id] = retry;
    await _storage.write(_key(task.id), retry.toJson());
  }

  bool _isCurrent(ScheduledTask task) => identical(_tasks[task.id], task);

  void _notify(ScheduledTask task, Object error, StackTrace stackTrace) {
    try {
      onTaskError?.call(task, error, stackTrace);
    } on Object catch (e) {
      _logger.error('onTaskError failed for task ${task.id}: $e');
    }
  }

  void _addJob(
    String name,
    FutureOr<void> Function() run,
    DateTime Function(DateTime now) next, {
    required bool everyProcess,
  }) {
    if (!everyProcess && !(_shardPlan?.isPrimary ?? true)) {
      return;
    }

    final job = _Job(name, run, next, next(_now()));
    _jobs.add(job);
    if (_started) {
      _armJob(job);
    }
  }

  DateTime _nextDaily(DateTime now, int hour, int minute) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    return today.isAfter(now)
        ? today
        : DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  void _armJob(_Job job) {
    if (_disposed) {
      return;
    }

    job.target = job.next(_now());
    _scheduleJob(job);
  }

  void _scheduleJob(_Job job) {
    job.timer = _createTimer(_delayUntil(job.target), () => _fire(job));
  }

  void _fire(_Job job) {
    if (_disposed) {
      return;
    }

    if (_now().isBefore(job.target)) {
      _scheduleJob(job);
      return;
    }

    job.target = job.next(_now());
    _scheduleJob(job);
    if (!job.busy) {
      _runJob(job);
    }
  }

  void _runJob(_Job job) {
    job.busy = true;
    final running = _guarded(job);
    _active.add(running);
    unawaited(running.whenComplete(() => _active.remove(running)));
  }

  Future<void> _guarded(_Job job) async {
    try {
      await job.run();
    } on Object catch (error) {
      _logger.error('Scheduled job "${job.name}" failed: $error');
    } finally {
      job.busy = false;
    }
  }
}
