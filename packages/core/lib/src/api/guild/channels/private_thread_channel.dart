import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

class PrivateThreadChannel({
  required EntityContext ctx,
  required final Snowflake _id,
  required final String _name,
  required final Snowflake _guildId,
  required final String channelId,
  required final ThreadMetadata metadata,
  required final String? lastMessageId,
  required final int rateLimitPerUser,
  required final DateTime? lastPinTimestamp,
  required final int messageCount,
  required final int flags,
  required final String ownerId,
  required final List<ChannelPermissionOverwrite> _permissions,
  ChannelProperties? properties,
}) extends GuildChannel implements ThreadChannel, MessageChannel {
  @override
  late final ChannelProperties properties;

  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  @override
  ChannelType get type => .guildPrivateThread;

  @override
  Snowflake get id => _id;

  @override
  String get name => _name;

  @override
  Snowflake get guildId => _guildId;

  @override
  int get position => 0;

  @override
  List<ChannelPermissionOverwrite> get permissions => _permissions;

  this {
    if (properties != null) {
      this.properties = properties;
    }
    methods = ChannelMethods(null, _id, ctx: ctx);
    messages = MessageManager(_id, guildId: _guildId, ctx: ctx);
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

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: guildId, builder: builder);
}
