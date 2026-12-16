import 'package:mineral/src/api/common/message.dart';

/// Things a searched message can have, usable in [MessageSearchQuery.has].
enum MessageSearchHas {
  image('image'),
  sound('sound'),
  video('video'),
  file('file'),
  sticker('sticker'),
  embed('embed'),
  link('link'),
  poll('poll'),
  snapshot('snapshot');

  final String value;

  const MessageSearchHas(this.value);
}

/// Author kinds usable in [MessageSearchQuery.authorType].
enum MessageSearchAuthorType {
  user('user'),
  bot('bot'),
  webhook('webhook');

  final String value;

  const MessageSearchAuthorType(this.value);
}

/// Embed kinds usable in [MessageSearchQuery.embedType].
enum MessageSearchEmbedType {
  image('image'),
  video('video'),
  gif('gif'),
  sound('sound'),
  article('article');

  final String value;

  const MessageSearchEmbedType(this.value);
}

/// Sorting algorithm of a message search.
enum MessageSearchSortBy {
  timestamp('timestamp'),
  relevance('relevance');

  final String value;

  const MessageSearchSortBy(this.value);
}

/// Sort direction of a message search.
enum MessageSearchSortOrder {
  asc('asc'),
  desc('desc');

  final String value;

  const MessageSearchSortOrder(this.value);
}

/// Filters of a guild message search, every field being optional.
final class MessageSearchQuery {
  final int? limit;
  final int? offset;
  final Object? maxId;
  final Object? minId;
  final int? slop;
  final String? content;
  final List<Object>? channelIds;
  final List<MessageSearchAuthorType>? authorType;
  final List<MessageSearchAuthorType>? notAuthorType;
  final List<Object>? authorIds;
  final List<Object>? mentions;
  final List<Object>? mentionsRoleIds;
  final bool? mentionEveryone;
  final List<Object>? repliedToUserIds;
  final List<Object>? repliedToMessageIds;
  final bool? pinned;
  final List<MessageSearchHas>? has;
  final List<MessageSearchHas>? notHas;
  final List<MessageSearchEmbedType>? embedType;
  final List<String>? embedProviders;
  final List<String>? linkHostnames;
  final List<String>? attachmentFilenames;
  final List<String>? attachmentExtensions;
  final MessageSearchSortBy? sortBy;
  final MessageSearchSortOrder? sortOrder;
  final bool? includeNsfw;

  const MessageSearchQuery({
    this.limit,
    this.offset,
    this.maxId,
    this.minId,
    this.slop,
    this.content,
    this.channelIds,
    this.authorType,
    this.notAuthorType,
    this.authorIds,
    this.mentions,
    this.mentionsRoleIds,
    this.mentionEveryone,
    this.repliedToUserIds,
    this.repliedToMessageIds,
    this.pinned,
    this.has,
    this.notHas,
    this.embedType,
    this.embedProviders,
    this.linkHostnames,
    this.attachmentFilenames,
    this.attachmentExtensions,
    this.sortBy,
    this.sortOrder,
    this.includeNsfw,
  });

  /// Builds the query string parameters of the request.
  ///
  /// An array parameter holds one entry per value: Discord expects the key
  /// to be repeated.
  Map<String, List<String>> toQuery() {
    List<String> join(Iterable<Object> values) => [
      for (final value in values) '$value',
    ];

    return {
      if (limit != null) 'limit': ['$limit'],
      if (offset != null) 'offset': ['$offset'],
      if (maxId != null) 'max_id': ['$maxId'],
      if (minId != null) 'min_id': ['$minId'],
      if (slop != null) 'slop': ['$slop'],
      if (content != null) 'content': [content!],
      if (channelIds != null && channelIds!.isNotEmpty)
        'channel_id': join(channelIds!),
      if ((authorType ?? const []).isNotEmpty ||
          (notAuthorType ?? const []).isNotEmpty)
        'author_type': join([
          ...?authorType?.map((e) => e.value),
          ...?notAuthorType?.map((e) => '-${e.value}'),
        ]),
      if (authorIds != null && authorIds!.isNotEmpty)
        'author_id': join(authorIds!),
      if (mentions != null && mentions!.isNotEmpty) 'mentions': join(mentions!),
      if (mentionsRoleIds != null && mentionsRoleIds!.isNotEmpty)
        'mentions_role_id': join(mentionsRoleIds!),
      if (mentionEveryone != null) 'mention_everyone': ['$mentionEveryone'],
      if (repliedToUserIds != null && repliedToUserIds!.isNotEmpty)
        'replied_to_user_id': join(repliedToUserIds!),
      if (repliedToMessageIds != null && repliedToMessageIds!.isNotEmpty)
        'replied_to_message_id': join(repliedToMessageIds!),
      if (pinned != null) 'pinned': ['$pinned'],
      if ((has ?? const []).isNotEmpty || (notHas ?? const []).isNotEmpty)
        'has': join([
          ...?has?.map((e) => e.value),
          ...?notHas?.map((e) => '-${e.value}'),
        ]),
      if (embedType != null && embedType!.isNotEmpty)
        'embed_type': join(embedType!.map((e) => e.value)),
      if (embedProviders != null && embedProviders!.isNotEmpty)
        'embed_provider': join(embedProviders!),
      if (linkHostnames != null && linkHostnames!.isNotEmpty)
        'link_hostname': join(linkHostnames!),
      if (attachmentFilenames != null && attachmentFilenames!.isNotEmpty)
        'attachment_filename': join(attachmentFilenames!),
      if (attachmentExtensions != null && attachmentExtensions!.isNotEmpty)
        'attachment_extension': join(attachmentExtensions!),
      if (sortBy != null) 'sort_by': [sortBy!.value],
      if (sortOrder != null) 'sort_order': [sortOrder!.value],
      if (includeNsfw != null) 'include_nsfw': ['$includeNsfw'],
    };
  }
}

/// The outcome of a guild message search.
final class MessageSearchResult {
  /// The matching messages, with Discord's nested arrays flattened.
  final List<Message> messages;

  /// The total number of messages matching the query.
  final int totalResults;

  /// Whether the guild is undergoing a deep historical indexing operation.
  final bool doingDeepHistoricalIndex;

  MessageSearchResult({
    required this.messages,
    required this.totalResults,
    required this.doingDeepHistoricalIndex,
  });
}

/// Thrown by a message search when Discord has not indexed the guild yet.
final class MessageSearchIndexNotReady implements Exception {
  /// How long Discord asks to wait before searching again.
  final Duration retryAfter;

  MessageSearchIndexNotReady(this.retryAfter);

  @override
  String toString() =>
      'MessageSearchIndexNotReady: retry after ${retryAfter.inMilliseconds} ms';
}
