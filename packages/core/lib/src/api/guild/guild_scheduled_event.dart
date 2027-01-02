import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

enum GuildScheduledEventStatus(final int value) {
  scheduled(1),
  active(2),
  completed(3),
  canceled(4),
  unknown(-1);

  factory of(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => unknown);
}

enum GuildScheduledEventEntityType(final int value) {
  stageInstance(1),
  voice(2),
  external(3),
  unknown(-1);

  factory of(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => unknown);
}

enum GuildScheduledEventPrivacyLevel(final int value) {
  guildOnly(2),
  unknown(-1);

  factory of(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => unknown);
}

final class GuildScheduledEventEntityMetadata({final String? location})
    with ValueEquality {
  @override
  List<Object?> get values => [location];

  Map<String, dynamic> toJson() => {if (location != null) 'location': location};
}

final class GuildScheduledEvent({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final Snowflake guildId,
  required final String name,
  required final DateTime scheduledStartTime,
  required final GuildScheduledEventPrivacyLevel privacyLevel,
  required final GuildScheduledEventStatus status,
  required final GuildScheduledEventEntityType entityType,
  final Snowflake? channelId,
  final Snowflake? creatorId,
  final String? description,
  final DateTime? scheduledEndTime,
  final Snowflake? entityId,
  final GuildScheduledEventEntityMetadata? entityMetadata,
  final int? userCount,
  final String? image,
}) with EntityEquality {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [
    id,
    guildId,
    name,
    scheduledStartTime,
    privacyLevel,
    status,
    entityType,
    channelId,
    creatorId,
    description,
    scheduledEndTime,
    entityId,
    entityMetadata,
    userCount,
    image,
  ];

  DataStoreContract get _datastore => _ctx.datastore;

  Future<Guild> resolveGuild() async {
    return _datastore.guild.getOrFail(guildId.value);
  }

  Future<T?> resolveChannel<T extends Channel>() async {
    if (channelId == null) {
      return null;
    }
    return _datastore.channel.get<T>(channelId!.value);
  }

  Future<User?> resolveCreator() async {
    if (creatorId == null) {
      return null;
    }
    return _datastore.user.get(creatorId!.value);
  }

  Future<GuildScheduledEvent> update({
    Object? channelId,
    GuildScheduledEventEntityMetadata? entityMetadata,
    String? name,
    GuildScheduledEventPrivacyLevel? privacyLevel,
    DateTime? scheduledStartTime,
    DateTime? scheduledEndTime,
    String? description,
    GuildScheduledEventEntityType? entityType,
    GuildScheduledEventStatus? status,
    String? image,
    String? reason,
  }) {
    return _datastore.scheduledEvent.update(
      guildId: guildId.value,
      id: id.value,
      channelId: channelId,
      entityMetadata: entityMetadata,
      name: name,
      privacyLevel: privacyLevel,
      scheduledStartTime: scheduledStartTime,
      scheduledEndTime: scheduledEndTime,
      description: description,
      entityType: entityType,
      status: status,
      image: image,
      reason: reason,
    );
  }

  Future<void> delete({String? reason}) {
    return _datastore.scheduledEvent.delete(
      guildId: guildId.value,
      id: id.value,
      reason: reason,
    );
  }

  Future<List<GuildScheduledEventUser>> fetchUsers({
    int? limit,
    bool? withMember,
    Object? before,
    Object? after,
  }) {
    return _datastore.scheduledEvent.fetchUsers(
      guildId: guildId.value,
      id: id.value,
      limit: limit,
      withMember: withMember,
      before: before,
      after: after,
    );
  }
}

final class GuildScheduledEventUser({
  required final Snowflake eventId,
  required final Snowflake userId,
  final Snowflake? memberId,
});
