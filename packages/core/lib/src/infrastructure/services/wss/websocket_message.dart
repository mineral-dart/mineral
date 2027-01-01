abstract interface class WebsocketMessage<T> {
  String get channelName;

  DateTime get createdAt;

  dynamic get originalContent;

  abstract T content;
}

final class WebsocketMessageImpl<T>({
  @override required final String channelName,
  @override required final dynamic originalContent,
  @override required var T content,
}) implements WebsocketMessage<T> {
  @override
  final DateTime createdAt = DateTime.now();
}
