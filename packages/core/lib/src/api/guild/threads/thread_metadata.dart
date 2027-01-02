import 'package:mineral/src/api/common/entity_equality.dart';

final class ThreadMetadata({
  required final bool archived,
  required final int? autoArchiveDuration,
  required final bool locked,
  final bool isPublic = true,
  final DateTime? archiveTimestamp,
}) with ValueEquality {
  @override
  List<Object?> get values => [
    archived,
    autoArchiveDuration,
    locked,
    isPublic,
    archiveTimestamp,
  ];

  factory fromMap(Map<String, dynamic> json) {
    return ThreadMetadata(
      archived: json['archived'] as bool? ?? false,
      autoArchiveDuration: json['auto_archive_duration'] as int?,
      locked: json['locked'] as bool? ?? false,
      archiveTimestamp: json['archive_timestamp'] != null
          ? DateTime.parse(json['archive_timestamp'] as String)
          : null,
    );
  }
}
