import 'package:mineral/src/api/common/activity.dart';
import 'package:mineral/src/api/common/types/status_type.dart';

final class Presence({
  required final DateTime? since,
  required final List<Activity> activities,
  required final StatusType status,
  required final bool afk,
}) {
  factory fromJson(Map<String, dynamic> json) {
    return Presence(
      since: json['since'] != null
          ? DateTime.parse(json['since'] as String)
          : null,
      activities: List.unmodifiable(
        (json['activities'] as Iterable<dynamic>).map(
          (e) => Activity.fromJson(e as Map<String, dynamic>),
        ),
      ),
      status: StatusType.values.firstWhere(
        (element) => element.value == json['status'],
        orElse: () => StatusType.offline,
      ),
      afk: json['afk'] as bool? ?? false,
    );
  }
}
