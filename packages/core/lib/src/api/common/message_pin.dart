import 'package:mineral/src/api/common/message.dart';

/// A pinned message together with the moment it was pinned.
final class MessagePin<T extends Message> {
  /// The pinned message.
  final T message;

  /// When the message was pinned.
  final DateTime pinnedAt;

  MessagePin({required this.message, required this.pinnedAt});
}

/// One page of the pins of a channel.
final class MessagePinPage<T extends Message> {
  /// The pins of this page, most recently pinned first.
  final List<MessagePin<T>> items;

  /// Whether more pins can be fetched with `before` set to the last `pinnedAt`.
  final bool hasMore;

  MessagePinPage({required this.items, required this.hasMore});
}
