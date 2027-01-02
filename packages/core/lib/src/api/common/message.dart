import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/components/message_component_parser.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

abstract interface class BaseMessage {
  ReactionManager get reactions;

  Snowflake get id;

  String get content;

  bool get authorIsBot;

  List<MessageEmbed> get embeds;

  /// The files attached to the message.
  List<Attachment> get attachments;

  /// The components of the message, typed like what [MessageBuilder] builds.
  ///
  /// A message sent with Components V2 has an empty [content] and carries
  /// its text in these components. A component Mineral cannot represent is
  /// an [UnknownComponent].
  /// ```dart
  /// final texts = message.components.whereType<TextDisplay>();
  /// final builder = MessageBuilder.fromComponents(message.components);
  /// ```
  List<MessageComponent> get components;

  /// The components of the message, as Discord sent them.
  List<Map<String, dynamic>> get rawComponents;

  Snowflake get channelId;

  Snowflake? get authorId;

  /// The username of the author, or the name of the webhook that sent the
  /// message.
  String? get authorName;

  /// The user who triggered the message when it is not the author.
  Snowflake? get actorId;

  DateTime get createdAt;

  DateTime? get updatedAt;

  /// The type of the message reference, if present.
  /// `null` for messages with no reference. [MessageReferenceType.forward]
  /// when the message is a forwarded message.
  MessageReferenceType? get referenceType;

  /// Snapshots of the forwarded messages, when [isForwarded] is `true`.
  List<MessageSnapshot> get snapshots;

  /// Whether this message is a forwarded message.
  bool get isForwarded;

  Future<T> resolveChannel<T extends Channel>();

  /// Reply to the message with a new message.
  ///
  /// ```dart
  /// {@macro message_component_builder}
  ///
  /// await message.reply(builder);
  /// ```
  Future<T> reply<T extends Message>(MessageBuilder builder);

  /// Edit the message with a new message. This object is not modified, the
  /// returned [Message] is.
  ///
  /// ```dart
  /// {@macro message_component_builder}
  ///
  /// await message.edit(builder);
  /// ```
  Future<Message> edit(MessageBuilder builder);

  /// Forward this message to another channel.
  ///
  /// ```dart
  /// final forwarded = await message.forward<Message>(targetChannelId);
  /// ```
  Future<T> forward<T extends Message>(Object targetChannelId);

  /// Pins the message in its channel.
  Future<void> pin();

  /// Unpins the message from its channel.
  Future<void> unpin();

  /// Deletes the message.
  Future<void> delete({String? reason});

  /// Replaces the attachments kept on the message.
  Future<T> updateAttachments<T extends Message>(
    List<AttachmentUpdate> attachments,
  );
}

abstract interface class GuildMessage implements BaseMessage {
  Snowflake get guildId;

  Future<Member> resolveMember({bool force = false});

  /// Resolve the guild where the message was sent.
  /// ```dart
  /// final guild = await message.resolveGuild();
  /// ```
  /// This will return a [Guild] object.
  /// If the guild is not cached, you can force the fetch by passing `force: true`.
  /// ```dart
  /// final guild = await message.resolveGuild(force: true);
  /// ```
  Future<Guild> resolveGuild({bool force = false});

  /// Publishes a message of an announcement channel to the channels that
  /// follow it. Does nothing in another type of channel.
  Future<void> crosspost();

  /// Creates a thread from the message.
  Future<T> createThread<T extends ThreadChannel>(ThreadChannelBuilder builder);
}

abstract interface class PrivateMessage implements BaseMessage {
  Future<User> resolveUser({bool force = false});
}

final class Message(
  final MessageProperties _properties, {
  required final EntityContext _ctx,
  @override final List<Attachment> attachments = const [],

  /// The user who triggered this message when it is not the author, e.g. the
  /// user who added the bot for a bot join message.
  @override final Snowflake? actorId,
}) with EntityEquality implements GuildMessage, PrivateMessage, BaseMessage {
  @override
  Object get identity => id;

  @override
  List<Object?> get values => [..._properties.values, attachments, actorId];

  DataStoreContract get _datastore => _ctx.datastore;
  @override
  final ReactionManager reactions = ReactionManager(
    _properties.id.value,
    _properties.channelId.value,
    ctx: _ctx,
  );

  @override
  Snowflake get id => _properties.id;

  @override
  String get content => _properties.content;

  @override
  bool get authorIsBot => _properties.authorIsBot;

  @override
  List<MessageEmbed> get embeds => _properties.embeds;

  @override
  late final List<MessageComponent> components =
      MessageComponentParser.parseAll(_properties.rawComponents);

  @override
  List<Map<String, dynamic>> get rawComponents => _properties.rawComponents;

  @override
  Snowflake get channelId => _properties.channelId;

  @override
  Snowflake get guildId => _properties.guildId!;

  @override
  Snowflake? get authorId => _properties.authorId;

  @override
  String? get authorName => _properties.authorName;

  @override
  DateTime get createdAt => _properties.createdAt;

  @override
  DateTime? get updatedAt => _properties.updatedAt;

  @override
  MessageReferenceType? get referenceType => _properties.referenceType;

  @override
  List<MessageSnapshot> get snapshots => _properties.snapshots;

  @override
  bool get isForwarded => referenceType == .forward;

  @override
  Future<Message> edit(MessageBuilder builder) {
    return _datastore.message.update<Message>(
      id: id.value,
      channelId: channelId.value,
      builder: builder,
      guildId: _properties.guildId?.value,
    );
  }

  @override
  Future<Member> resolveMember({bool force = false}) async {
    final authorId = this.authorId;
    final member = authorId == null
        ? null
        : await _datastore.member.get(
            guildId.value,
            authorId.value,
            force: force,
          );
    return member ?? (throw EntityNotFoundException('member', authorId));
  }

  @override
  Future<User> resolveUser({bool force = false}) async {
    final authorId = this.authorId;
    final user = authorId == null
        ? null
        : await _datastore.user.get(authorId.value, force: force);
    return user ?? (throw EntityNotFoundException('user', authorId));
  }

  @override
  Future<T> resolveChannel<T extends Channel>() async {
    return _datastore.channel
        .get<T>(channelId.value)
        .orNotFound('channel', channelId);
  }

  @override
  Future<Guild> resolveGuild({bool force = false}) =>
      _datastore.guild.getOrFail(guildId.value, force: force);

  @override
  Future<T> reply<T extends Message>(MessageBuilder builder) async {
    return _datastore.message.reply(
      id,
      channelId,
      builder,
      guildId: _properties.guildId?.value,
    );
  }

  @override
  Future<T> forward<T extends Message>(Object targetChannelId) async {
    return _datastore.message.forward<T>(
      targetChannelId,
      messageId: id,
      sourceChannelId: channelId,
    );
  }

  /// Pin the message.
  ///
  /// ```dart
  /// await message.pin();
  /// ```
  @override
  Future<void> pin() async {
    await _datastore.message.pin(channelId, id);
  }

  /// Unpin the message.
  ///
  /// ```dart
  /// await message.unpin();
  /// ```
  @override
  Future<void> unpin() async {
    await _datastore.message.unpin(channelId, id);
  }

  /// Crosspost the message.
  ///
  /// ```dart
  /// await message.crosspost(); // only works for guild announcements
  /// ```
  @override
  Future<void> crosspost() async {
    final channel = await resolveChannel();
    if (channel.type != .guildAnnouncement) {
      return;
    }

    await _datastore.message.crosspost(channelId, id);
  }

  /// Delete the message.
  ///
  /// ```dart
  /// await message.delete();
  /// ```
  @override
  Future<void> delete({String? reason}) =>
      _datastore.message.delete(channelId, id, reason: reason);

  /// Keep only [attachments] on the message and apply their new description
  /// or spoiler state. An attachment left out of the list is removed.
  ///
  /// ```dart
  /// await message.updateAttachments([
  ///   AttachmentUpdate(attachment.id, isSpoiler: true),
  /// ]);
  /// ```
  @override
  Future<T> updateAttachments<T extends Message>(
    List<AttachmentUpdate> attachments,
  ) => _datastore.message.updateAttachments<T>(
    id: id.value,
    channelId: channelId.value,
    attachments: attachments,
    guildId: _properties.guildId?.value,
  );

  /// Create a thread from the message.
  /// ```dart
  /// final thread = await message.createThread<PublicThreadChannel>(builder);
  /// ```
  /// This will return a [ThreadChannel] object.
  /// The `builder` parameter is a [ThreadChannelBuilder] object.
  /// ```dart
  /// final builder = ChannelBuilder.thread(ChannelType.guildPublicThread)
  ///   ..setDefaultAutoArchiveDuration(Duration(seconds: 3600));
  ///
  ///  final thread = await message.createThread<PublicThreadChannel>(builder);
  ///  ```
  @override
  Future<T> createThread<T extends ThreadChannel>(
    ThreadChannelBuilder builder,
  ) => _datastore.thread.createFromMessage<T>(
    guildId.value,
    channelId.value,
    id.value,
    builder,
  );
}
