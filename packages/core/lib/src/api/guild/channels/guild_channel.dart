import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

abstract class GuildChannel with EntityEquality implements Channel {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => properties.values;

  DataStoreContract get _dataStore => properties.ctx.datastore;

  ChannelProperties get properties;

  ChannelMethods get methods;

  @override
  Snowflake get id => properties.id;

  @override
  ChannelType get type => properties.type;

  String get name => properties.name!;

  @override
  DateTime get createdAt => id.createdAt;

  Snowflake get guildId => properties.guildId!;

  int get position => properties.position!;

  List<ChannelPermissionOverwrite> get permissions => properties.permissions;

  Snowflake? get categoryId => properties.categoryId;

  /// Whether the channel is hidden from the bot, its [name] then being
  /// `___hidden___`.
  bool get isObfuscated => properties.isObfuscated;

  /// Resolves the [Guild] the channel belongs to.
  Future<Guild> resolveGuild({bool force = false}) =>
      _dataStore.guild.getOrFail(guildId.value, force: force);

  /// Resolves the parent [GuildCategoryChannel], or `null` when the channel
  /// has no category.
  Future<GuildCategoryChannel?> resolveCategory({bool force = false}) async {
    final id = categoryId;
    if (id == null) {
      return null;
    }

    final channel = await _dataStore.channel.get<Channel>(
      id.value,
      force: force,
    );
    return channel is GuildCategoryChannel ? channel : null;
  }

  /// Updates the channel and returns the updated one, which has another class
  /// when the builder changes the type. This object is not modified.
  Future<GuildChannel> update(
    ChannelBuilderContract builder, {
    String? reason,
  }) => _dataStore.channel.update<GuildChannel>(
    id.value,
    builder,
    guildId: guildId.value,
    reason: reason,
  );

  Future<GuildChannel> setName(String name, {String? reason}) =>
      methods.setName<GuildChannel>(name, reason: reason);

  Future<GuildChannel> setPosition(int position, {String? reason}) =>
      methods.setPosition<GuildChannel>(position, reason: reason);

  Future<void> delete({String? reason}) => methods.delete(reason: reason);

  /// Creates the permission overwrite of a role or a member, or replaces the
  /// one it already has in this channel. The other overwrites are kept.
  ///
  /// The bot needs [Permission.manageRoles]. [permissions] does not change on
  /// this object.
  /// ```dart
  /// await channel.setPermissionOverwrite(
  ///   ChannelPermissionOverwrite.member(
  ///     member.id,
  ///     allow: [Permission.viewChannel, Permission.sendMessages],
  ///   ),
  ///   reason: 'Added to the ticket',
  /// );
  /// ```
  Future<void> setPermissionOverwrite(
    ChannelPermissionOverwrite overwrite, {
    String? reason,
  }) => methods.setPermissionOverwrite(overwrite, reason: reason);

  /// Removes the permission overwrite of the role or member [id].
  /// ```dart
  /// await channel.removePermissionOverwrite(member.id);
  /// ```
  Future<void> removePermissionOverwrite(Object id, {String? reason}) =>
      methods.removePermissionOverwrite(id, reason: reason);

  @override
  T cast<T extends Channel>() => this as T;
}

/// Makes [setName] and [setPosition] return the concrete channel.
mixin GuildChannelEdits<T extends GuildChannel> on GuildChannel {
  @override
  Future<T> setName(String name, {String? reason}) =>
      methods.setName<T>(name, reason: reason);

  @override
  Future<T> setPosition(int position, {String? reason}) =>
      methods.setPosition<T>(position, reason: reason);
}
