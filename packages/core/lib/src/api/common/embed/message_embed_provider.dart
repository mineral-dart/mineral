final class const MessageEmbedProvider({
  required final String? name,
  required final String? url,
}) {
  factory fromJson(Map<String, dynamic> json) {
    return MessageEmbedProvider(
      name: json['name'] as String?,
      url: json['url'] as String?,
    );
  }
}
