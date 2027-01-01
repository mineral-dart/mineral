abstract interface class WebsocketRequestedMessage {
  DateTime get createdAt;

  String get channelName;

  dynamic content;
}

final class WebsocketRequestedMessageImpl({
  @override required final String channelName,
  @override required var dynamic content,
}) implements WebsocketRequestedMessage {
  @override
  final DateTime createdAt = DateTime.now();
}
