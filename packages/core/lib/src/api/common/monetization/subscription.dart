import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/monetization/subscription_status.dart';
import 'package:mineral/src/api/common/snowflake.dart';

final class const Subscription({
  required final Snowflake id,
  required final Snowflake userId,
  required final List<Snowflake> skuIds,
  required final List<Snowflake> entitlementIds,
  required final DateTime currentPeriodStart,
  required final DateTime currentPeriodEnd,
  required final SubscriptionStatus status,
  final List<Snowflake>? renewalSkuIds,
  final DateTime? canceledAt,
  final String? country,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    userId,
    skuIds.toSet(),
    entitlementIds.toSet(),
    currentPeriodStart,
    currentPeriodEnd,
    status,
    renewalSkuIds?.toSet(),
    canceledAt,
    country,
  ];

  factory fromJson(Map<String, dynamic> json) {
    final canceledAtRaw = json['canceled_at'] as String?;

    final rawRenewalSkuIds = json['renewal_sku_ids'] as List<dynamic>?;

    return Subscription(
      id: Snowflake.parse(json['id']),
      userId: Snowflake.parse(json['user_id']),
      skuIds: (json['sku_ids'] as List<dynamic>).map(Snowflake.parse).toList(),
      entitlementIds: (json['entitlement_ids'] as List<dynamic>)
          .map(Snowflake.parse)
          .toList(),
      renewalSkuIds: rawRenewalSkuIds?.map(Snowflake.parse).toList(),
      currentPeriodStart: DateTime.parse(
        json['current_period_start'] as String,
      ),
      currentPeriodEnd: DateTime.parse(json['current_period_end'] as String),
      status: SubscriptionStatus.from(json['status'] as int),
      canceledAt: canceledAtRaw != null ? DateTime.parse(canceledAtRaw) : null,
      country: json['country'] as String?,
    );
  }
}
