import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/monetization/sku_type.dart';
import 'package:mineral/src/api/common/snowflake.dart';

final class const Sku({
  required final Snowflake id,
  required final SkuType type,
  required final Snowflake applicationId,
  required final String name,
  required final String slug,
  required final int flags,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [id, type, applicationId, name, slug, flags];

  factory fromJson(Map<String, dynamic> json) {
    return Sku(
      id: Snowflake.parse(json['id']),
      type: SkuType.from(json['type'] as int),
      applicationId: Snowflake.parse(json['application_id']),
      name: json['name'] as String,
      slug: json['slug'] as String,
      flags: json['flags'] as int,
    );
  }
}
