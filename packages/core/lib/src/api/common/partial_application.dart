import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';

final class const PartialApplication({
  required final Snowflake id,
  required final int flags,
}) with ValueEquality {
  @override
  List<Object?> get values => [id, flags];

  factory fromJson(Map<String, dynamic> json) {
    return PartialApplication(
      id: Snowflake.parse(json['id']),
      flags: int.tryParse('${json['flags_new']}') ?? json['flags'] as int,
    );
  }
}
