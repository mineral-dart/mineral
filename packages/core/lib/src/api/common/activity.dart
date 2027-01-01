import 'package:mineral/src/api/common/activity_assets.dart';
import 'package:mineral/src/api/common/activity_emoji.dart';
import 'package:mineral/src/api/common/types/activity_status_display_type.dart';
import 'package:mineral/src/api/common/types/activity_type.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';

final class Activity({
  required final String name,
  required final ActivityType type,
  required final String? url,
  required final DateTime createdAt,
  required final String? details,
  required final String? state,
  required final ActivityEmoji? emoji,

  /// URL linked when clicking on the state text.
  final String? stateUrl,

  /// URL linked when clicking on the details text.
  final String? detailsUrl,

  /// Which field is displayed in the member list status text.
  final ActivityStatusDisplayType? statusDisplayType,

  /// Images and texts attached to the activity.
  final ActivityAssets? assets,
}) {
  factory fromJson(Map<String, dynamic> json) {
    return Activity(
      name: json['name'] as String,
      type: ActivityType.values.firstWhere(
        (element) => element.value == json['type'],
        orElse: () => ActivityType.unknown,
      ),
      url: json['url'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at'] as int),
      details: json['details'] as String?,
      state: json['state'] as String?,
      emoji: Helper.createOrNull(
        field: json['emoji'],
        fn: () {
          final emoji = json['emoji'] as Map<String, dynamic>;
          return ActivityEmoji(
            name: emoji['name'] as String,
            id: emoji['id'] as String?,
            animated: emoji['animated'] as bool? ?? false,
          );
        },
      ),
      stateUrl: json['state_url'] as String?,
      detailsUrl: json['details_url'] as String?,
      statusDisplayType: ActivityStatusDisplayType.fromValue(
        json['status_display_type'] as int?,
      ),
      assets: Helper.createOrNull(
        field: json['assets'],
        fn: () =>
            ActivityAssets.fromJson(json['assets'] as Map<String, dynamic>),
      ),
    );
  }
}
