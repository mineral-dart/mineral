import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

/// A thread of a guild, public, private or attached to an announcement.
///
/// ```dart
/// final thread = await guild.channels.get<PublicThreadChannel>(id);
/// await thread.setArchived(true);
/// ```
abstract class ThreadChannel(
  @override final ChannelProperties properties,
  final ThreadMetadata metadata,
) extends GuildChannel implements MessageChannel {
  DataStoreContract get _datastore => properties.ctx.datastore;

  @override
  List<Object?> get values => [...super.values, metadata];

  @override
  late final ChannelMethods methods;

  @override
  late final MessageManager<GuildMessage> messages;

  @override
  String get name => properties.name ?? '';

  /// Always 0: a thread has no position.
  @override
  int get position => 0;

  /// The channel the thread was started in.
  Snowflake? get parentId => properties.categoryId;

  /// The user who started the thread.
  Snowflake? get ownerId => Snowflake.nullable(properties.ownerId);

  Snowflake? get lastMessageId => properties.lastMessageId;

  DateTime? get lastPinTimestamp {
    final value = properties.lastPinTimestamp;
    return value == null ? null : DateTime.tryParse(value);
  }

  /// The seconds a member waits between two messages, 0 when there is no limit.
  int get rateLimitPerUser => properties.rateLimitPerUser ?? 0;

  int get messageCount => properties.messageCount ?? 0;

  int get memberCount => properties.memberCount ?? 0;

  /// The messages sent in the thread, including the deleted ones.
  int get totalMessageSent => properties.totalMessageSent ?? 0;

  int get flags => properties.flags ?? 0;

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

  /// Archives or unarchives the thread.
  /// ```dart
  /// await thread.setArchived(true, reason: 'Incident resolved');
  /// ```
  Future<ThreadChannel> setArchived(bool archived, {String? reason}) =>
      methods.setArchived<ThreadChannel>(archived, reason: reason);

  /// Locks or unlocks the thread.
  /// ```dart
  /// await thread.setLocked(true, reason: 'Incident resolved');
  /// ```
  Future<ThreadChannel> setLocked(bool locked, {String? reason}) =>
      methods.setLocked<ThreadChannel>(locked, reason: reason);

  /// Sets the time of inactivity after which the thread archives itself.
  /// ```dart
  /// await thread.setAutoArchiveDuration(Duration(hours: 24));
  /// ```
  Future<ThreadChannel> setAutoArchiveDuration(
    Duration value, {
    String? reason,
  }) => methods.setAutoArchiveDuration<ThreadChannel>(value, reason: reason);

  Future<ThreadChannel> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser<ThreadChannel>(value, reason: reason);

  /// Adds a user to the thread, which must not be archived.
  /// ```dart
  /// await thread.addMember(member.id);
  /// ```
  Future<void> addMember(Object userId) => methods.addThreadMember(userId);

  /// Removes a user from the thread, which must not be archived.
  Future<void> removeMember(Object userId) =>
      methods.removeThreadMember(userId);

  /// Resolves the user who started the thread, or `null` when there is none or
  /// Discord does not know them.
  Future<User?> resolveOwner() async {
    final id = ownerId;
    return id == null ? null : _datastore.user.get(id.value);
  }

  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send(guildId: guildId, builder: builder);
}

mixin ThreadEdits<T extends ThreadChannel> on ThreadChannel {
  @override
  Future<T> setArchived(bool archived, {String? reason}) =>
      methods.setArchived<T>(archived, reason: reason);

  @override
  Future<T> setLocked(bool locked, {String? reason}) =>
      methods.setLocked<T>(locked, reason: reason);

  @override
  Future<T> setAutoArchiveDuration(Duration value, {String? reason}) =>
      methods.setAutoArchiveDuration<T>(value, reason: reason);

  @override
  Future<T> setRateLimitPerUser(Duration value, {String? reason}) =>
      methods.setRateLimitPerUser<T>(value, reason: reason);
}
