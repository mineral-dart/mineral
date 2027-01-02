import 'package:mineral/src/api/common/emoji.dart';
import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';

class const PartialEmoji(
  final Snowflake? id,
  final String name,
  final bool animated,
) with EntityEquality {
  @override
  Object get identity => id ?? name;

  @override
  List<Object?> get values => [id, name, animated];

  factory fromUnicode(String value) => PartialEmoji(null, value, false);

  factory fromEmoji(Emoji emoji) =>
      PartialEmoji(emoji.id, emoji.name, emoji.animated);

  Map<String, dynamic> toJson() => {
    'id': id?.value,
    'name': name,
    'animated': animated,
  };
}
