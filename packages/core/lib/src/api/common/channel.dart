import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';

abstract class Channel with EntityEquality {
  @override
  Object get identity => id;

  Snowflake get id;
  ChannelType get type;
  DateTime get createdAt => id.createdAt;
  T cast<T extends Channel>() => this as T;
}

final class UnknownChannel({
  @override required final Snowflake id,
  required final String name,
}) extends Channel {
  @override
  List<Object?> get values => [id, name, type];

  @override
  final ChannelType type = .unknown;
}
