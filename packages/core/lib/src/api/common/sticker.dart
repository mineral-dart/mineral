import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/format_type.dart';
import 'package:mineral/src/api/common/types/sticker_type.dart';

final class Sticker({
  required final Snowflake id,
  required final String name,
  required final StickerType type,
  required final bool isAvailable,
  final String? packId,
  final String? description,
  final String? tags,
  final String? asset,
  final FormatType? formatType,
  final int? sortValue,
  final Snowflake? guildId,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    name,
    type,
    isAvailable,
    packId,
    description,
    tags,
    asset,
    formatType,
    sortValue,
    guildId,
  ];
}
