import 'package:mineral/src/api/common/message.dart';

/// A pinned message together with the moment it was pinned.
final class MessagePin<T extends Message>({
  /// The pinned message.
  required final T message,

  /// When the message was pinned.
  required final DateTime pinnedAt,
});

/// One page of the pins of a channel.
final class MessagePinPage<T extends Message>({
  /// The pins of this page, most recently pinned first.
  required final List<MessagePin<T>> items,

  /// Whether more pins can be fetched with `before` set to the last `pinnedAt`.
  required final bool hasMore,
});
