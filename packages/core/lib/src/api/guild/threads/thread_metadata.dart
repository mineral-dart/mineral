final class ThreadMetadata {
  final bool archived;
  final int? autoArchiveDuration;
  final bool locked;
  final DateTime? archiveTimestamp;
  final bool isPublic;

  ThreadMetadata({
    required this.archived,
    required this.autoArchiveDuration,
    required this.locked,
    this.isPublic = true,
    this.archiveTimestamp,
  });

  factory ThreadMetadata.fromMap(Map<String, dynamic> json) {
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
