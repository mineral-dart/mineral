import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

enum WebhookType(final int value) {
  incoming(1),
  channelFollower(2),
  application(3),
  unknown(-1);

  factory of(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => unknown);
}

final class Webhook({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final WebhookType type,
  final Snowflake? guildId,
  final Snowflake? channelId,
  final Snowflake? userId,
  final String? name,
  final String? avatar,
  final String? token,
  final Snowflake? applicationId,
  final String? url,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    type,
    guildId,
    channelId,
    userId,
    name,
    avatar,
    token,
    applicationId,
    url,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  Future<T?> resolveChannel<T extends Channel>() async {
    if (channelId == null) {
      return null;
    }
    return _datastore.channel.get<T>(channelId!.value);
  }

  Future<User?> resolveOwner() async {
    if (userId == null) {
      return null;
    }
    return _datastore.user.get(userId!.value);
  }

  Future<Webhook> update({
    String? name,
    String? avatar,
    Object? channelId,
    String? reason,
  }) {
    return _datastore.webhook.update(
      id: id.value,
      name: name,
      avatar: avatar,
      channelId: channelId,
      reason: reason,
    );
  }

  Future<void> delete({String? reason}) {
    return _datastore.webhook.delete(id: id.value, reason: reason);
  }
}
