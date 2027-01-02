import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

class PublicThreadChannel(
  @override final ChannelProperties properties,
  final ThreadMetadata metadata,
) extends GuildChannel implements ThreadChannel, MessageChannel {
  DataStoreContract get _datastore => properties.ctx.datastore;

  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  int get rateLimitPerUser => properties.rateLimitPerUser!;

  Snowflake? get lastMessageId => properties.lastMessageId;

  int get bitrate => properties.bitrate!;

  int get userLimit => properties.userLimit!;

  String? get rtcRegion => properties.rtcRegion;

  Snowflake get ownerId => Snowflake.parse(properties.ownerId!);

  DateTime? get lastPinTimestamp => properties.lastPinTimestamp != null
      ? DateTime.tryParse(properties.lastPinTimestamp!)
      : null;

  int get messageCount => properties.messageCount!;

  int get flags => properties.flags!;

  int get memberCount => properties.memberCount!;

  int get totalMessageSent => properties.totalMessageSent!;

  Snowflake? get parentId => properties.categoryId;

  this {
    methods = ChannelMethods(
      properties.guildId!,
      properties.id,
      ctx: properties.ctx,
    );
    messages = MessageManager(
      properties.id,
      guildId: properties.guildId,
      ctx: properties.ctx,
    );
  }

  Future<void> setDescription(String description, {String? reason}) =>
      methods.setDescription(description, reason: reason);

  Future<void> setCategory(Object categoryId, {String? reason}) =>
      methods.setCategory(categoryId, reason: reason);

  Future<void> setNsfw(bool nsfw, {String? reason}) =>
      methods.setNsfw(nsfw, reason: reason);

  /// Archives or unarchives the thread.
  /// ```dart
  /// await thread.setArchived(true, reason: 'Incident resolved');
  /// ```
  Future<void> setArchived(bool archived, {String? reason}) =>
      methods.setArchived(archived, reason: reason);

  /// Locks or unlocks the thread.
  /// ```dart
  /// await thread.setLocked(true, reason: 'Incident resolved');
  /// ```
  Future<void> setLocked(bool locked, {String? reason}) =>
      methods.setLocked(locked, reason: reason);

  @override
  Future<void> addMember(Object userId) => methods.addThreadMember(userId);

  @override
  Future<void> removeMember(Object userId) =>
      methods.removeThreadMember(userId);

  Future<void> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser(value, reason: reason);

  Future<void> setDefaultAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setDefaultAutoArchiveDuration(value, reason: reason);

  Future<void> setDefaultThreadRateLimitPerUser(
    Duration value, {
    String? reason,
  }) => methods.setDefaultThreadRateLimitPerUser(value, reason: reason);

  Future<User> resolveOwner() async {
    return _datastore.user.get(ownerId.value).orNotFound('user', ownerId);
  }

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: guildId, builder: builder);
}
