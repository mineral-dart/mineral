/// A unit of work saved to run at a given date.
final class ScheduledTask {
  /// Unique identifier.
  final String id;

  /// Name of the handler that runs the task.
  final String name;

  /// When the task must run, in UTC.
  final DateTime runAt;

  final Map<String, dynamic> data;

  /// Number of failed runs so far.
  final int attempts;

  ScheduledTask({
    required this.id,
    required this.name,
    required DateTime runAt,
    this.data = const {},
    this.attempts = 0,
  }) : runAt = runAt.toUtc();

  factory ScheduledTask.fromJson(Map<String, dynamic> json) {
    return ScheduledTask(
      id: json['id'] as String,
      name: json['name'] as String,
      runAt: DateTime.parse(json['runAt'] as String),
      data: Map<String, dynamic>.from(json['data'] as Map),
      attempts: json['attempts'] as int? ?? 0,
    );
  }

  ScheduledTask copyWith({DateTime? runAt, int? attempts}) {
    return ScheduledTask(
      id: id,
      name: name,
      runAt: runAt ?? this.runAt,
      data: data,
      attempts: attempts ?? this.attempts,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'runAt': runAt.toIso8601String(),
      'data': data,
      'attempts': attempts,
    };
  }
}
