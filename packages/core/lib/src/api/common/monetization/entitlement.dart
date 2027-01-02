import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/monetization/entitlement_type.dart';
import 'package:mineral/src/api/common/snowflake.dart';

final class const Entitlement({
  required final Snowflake id,
  required final Snowflake skuId,
  required final Snowflake applicationId,
  required final EntitlementType type,
  required final bool deleted,
  final Snowflake? userId,
  final DateTime? startsAt,
  final DateTime? endsAt,
  final Snowflake? guildId,
  final bool? consumed,
  final Snowflake? subscriptionId,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    skuId,
    applicationId,
    type,
    deleted,
    userId,
    startsAt,
    endsAt,
    guildId,
    consumed,
    subscriptionId,
  ];

  /// Whether it gives access right now: not deleted, not consumed, started and
  /// not ended.
  bool get isActive {
    final now = DateTime.now();
    return !deleted &&
        consumed != true &&
        !(startsAt?.isAfter(now) ?? false) &&
        !(endsAt?.isBefore(now) ?? false);
  }

  factory fromJson(Map<String, dynamic> json) {
    final startsAtRaw = json['starts_at'] as String?;
    final endsAtRaw = json['ends_at'] as String?;

    return Entitlement(
      id: Snowflake.parse(json['id']),
      skuId: Snowflake.parse(json['sku_id']),
      applicationId: Snowflake.parse(json['application_id']),
      userId: Snowflake.nullable(json['user_id']),
      type: EntitlementType.from(json['type'] as int),
      deleted: json['deleted'] as bool? ?? false,
      startsAt: startsAtRaw != null ? DateTime.parse(startsAtRaw) : null,
      endsAt: endsAtRaw != null ? DateTime.parse(endsAtRaw) : null,
      guildId: Snowflake.nullable(json['guild_id']),
      consumed: json['consumed'] as bool?,
      subscriptionId: Snowflake.nullable(json['subscription_id']),
    );
  }
}
