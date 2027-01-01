import 'package:mineral/api.dart';

class BotActivity({
  required var GamePresence type,
  var String? name,
  var String? url,
  var PartialEmoji? emoji,
  var String? state,
}) {
  Object toJson() {
    return {
      'name': name,
      'type': type.value,
      if (url != null) 'url': url,
      if (state != null) 'state': state,
    };
  }

  factory playing(String name) {
    return BotActivity(name: name, type: GamePresence.game);
  }

  factory watching(String name) {
    return BotActivity(name: name, type: GamePresence.watching);
  }

  factory listening(String name) {
    return BotActivity(name: name, type: GamePresence.listening);
  }

  factory streaming(String name, String url) {
    return BotActivity(name: name, type: GamePresence.streaming, url: url);
  }
}
