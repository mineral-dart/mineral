import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/enums/integration_expire_behavior.dart';

/// Minimal account info bundled with every Integration.
final class const IntegrationAccount({
  /// The account id (string — not a snowflake on Discord's side).
  required final String id,

  /// The account name.
  required final String name,
}) with ValueEquality {
  @override
  List<Object?> get values => [id, name];

  factory fromJson(Map<String, dynamic> json) {
    return IntegrationAccount(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }
}

/// Minimal application info optionally bundled with an Integration.
final class const IntegrationApplication({
  /// The application id.
  required final Snowflake id,

  /// The application name.
  required final String name,

  /// The application description.
  required final String description,

  /// Optional icon hash.
  final String? icon,
}) with ValueEquality {
  @override
  List<Object?> get values => [id, name, description, icon];

  factory fromJson(Map<String, dynamic> json) {
    return IntegrationApplication(
      id: Snowflake.parse(json['id']),
      name: json['name'] as String,
      icon: json['icon'] as String?,
      description: json['description'] as String,
    );
  }
}

/// A Discord guild integration (Twitch, YouTube, Discord, guild_subscription…).
final class const Integration({
  required final Snowflake id,
  required final String name,

  /// Type string: `twitch`, `youtube`, `discord`, or `guild_subscription`.
  required final String type,
  required final bool enabled,
  required final IntegrationAccount account,
  final bool? syncing,
  final Snowflake? roleId,
  final bool? enableEmoticons,
  final IntegrationExpireBehavior? expireBehavior,
  final int? expireGracePeriod,

  /// The id of the user associated with the integration (if any).
  final Snowflake? userId,
  final DateTime? syncedAt,
  final int? subscriberCount,
  final bool? revoked,
  final IntegrationApplication? application,
  final List<String>? scopes,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    name,
    type,
    enabled,
    account,
    syncing,
    roleId,
    enableEmoticons,
    expireBehavior,
    expireGracePeriod,
    userId,
    syncedAt,
    subscriberCount,
    revoked,
    application,
    scopes?.toSet(),
  ];

  factory fromJson(Map<String, dynamic> json) {
    final expireBehaviorRaw = json['expire_behavior'] as int?;
    final expireBehavior = expireBehaviorRaw == null
        ? null
        : IntegrationExpireBehavior.values.firstWhere(
            (e) => e.value == expireBehaviorRaw,
            orElse: () => throw ArgumentError(
              'Unknown IntegrationExpireBehavior value: $expireBehaviorRaw',
            ),
          );

    final userRaw = json['user'] as Map<String, dynamic>?;
    final userId = userRaw != null ? Snowflake.nullable(userRaw['id']) : null;

    final applicationRaw = json['application'] as Map<String, dynamic>?;
    final application = applicationRaw != null
        ? IntegrationApplication.fromJson(applicationRaw)
        : null;

    final syncedAtRaw = json['synced_at'] as String?;
    final syncedAt = syncedAtRaw != null ? DateTime.parse(syncedAtRaw) : null;

    final rawScopes = json['scopes'] as List<dynamic>?;
    final scopes = rawScopes?.cast<String>();

    return Integration(
      id: Snowflake.parse(json['id']),
      name: json['name'] as String,
      type: json['type'] as String,
      enabled: json['enabled'] as bool,
      syncing: json['syncing'] as bool?,
      roleId: Snowflake.nullable(json['role_id']),
      enableEmoticons: json['enable_emoticons'] as bool?,
      expireBehavior: expireBehavior,
      expireGracePeriod: json['expire_grace_period'] as int?,
      userId: userId,
      account: IntegrationAccount.fromJson(
        Map<String, dynamic>.from(json['account'] as Map),
      ),
      syncedAt: syncedAt,
      subscriberCount: json['subscriber_count'] as int?,
      revoked: json['revoked'] as bool?,
      application: application,
      scopes: scopes,
    );
  }
}
