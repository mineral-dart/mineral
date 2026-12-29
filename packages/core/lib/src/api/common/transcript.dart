import 'package:mineral/api.dart';

/// Formats [messages], in the order given, as the text of a transcript.
String formatTranscript(Iterable<BaseMessage> messages) {
  final buffer = StringBuffer();
  for (final message in messages) {
    final date = message.createdAt.toUtc().toIso8601String();
    final author = message.authorName ?? message.authorId?.value ?? 'unknown';
    final body = [
      if (message.content.isNotEmpty) message.content,
      ..._texts(message.rawComponents),
      for (final embed in message.embeds) ...[?embed.title, ?embed.description],
      for (final attachment in message.attachments) attachment.url,
    ].join('\n');

    buffer.writeln('[$date] $author: $body');
  }
  return buffer.toString();
}

Iterable<String> _texts(Iterable<dynamic> components) sync* {
  for (final component in components.whereType<Map<dynamic, dynamic>>()) {
    final content = component['content'];
    if (component['type'] == ComponentType.textDisplay.value &&
        content is String) {
      yield content;
    }
    yield* _texts(component['components'] as List<dynamic>? ?? const []);
    if (component['type'] == ComponentType.collapsible.value) {
      final items = component['items'] as List<dynamic>? ?? const [];
      for (final item in items.whereType<Map<dynamic, dynamic>>()) {
        yield '${item['label']}';
        yield* _texts(item['components'] as List<dynamic>? ?? const []);
      }
    }
  }
}
