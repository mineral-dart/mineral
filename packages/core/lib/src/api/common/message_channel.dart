import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/api/common/managers/message_manager.dart';
import 'package:mineral/src/api/common/message.dart';

/// A channel in which the bot can read and send messages: text, announcement,
/// voice and stage channels, threads and direct messages.
///
/// ```dart
/// final channel = await message.resolveChannel<MessageChannel>();
/// await channel.send(MessageBuilder.text('Hello'));
/// ```
abstract interface class MessageChannel implements Channel {
  MessageManager<BaseMessage> get messages;

  Future<T> send<T extends Message>(MessageBuilder builder);
}
