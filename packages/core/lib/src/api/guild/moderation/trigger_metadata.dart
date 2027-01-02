import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/guild/moderation/enums/keyword_preset_type.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class TriggerMetadata({
  required final List<String> keywordFilter,
  required final List<String> regexPatterns,
  required final List<KeywordPresetType> presets,
  required final List<String> allowList,
  final int? mentionTotalLimit,
  final bool? mentionRaidProtectionEnabled,
}) with ValueEquality {
  @override
  List<Object?> get values => [
    keywordFilter,
    regexPatterns,
    presets.toSet(),
    allowList,
    mentionTotalLimit,
    mentionRaidProtectionEnabled,
  ];

  factory fromJson(Map<String, dynamic> json) {
    return TriggerMetadata(
      keywordFilter: List.unmodifiable(
        List<String>.from(json['keyword_filter'] as Iterable<dynamic>? ?? []),
      ),
      regexPatterns: List.unmodifiable(
        List<String>.from(json['regex_patterns'] as Iterable<dynamic>? ?? []),
      ),
      presets: List.unmodifiable(
        (json['presets'] as List<dynamic>?)
                ?.map(
                  (e) => findInEnum(
                    KeywordPresetType.values,
                    e,
                    orElse: KeywordPresetType.unknown,
                  ),
                )
                .whereType<KeywordPresetType>()
                .toList() ??
            [],
      ),
      allowList: List.unmodifiable(
        List<String>.from(json['allow_list'] as Iterable<dynamic>? ?? []),
      ),
      mentionTotalLimit: json['mention_total_limit'] as int?,
      mentionRaidProtectionEnabled:
          json['mention_raid_protection_enabled'] as bool?,
    );
  }
}
