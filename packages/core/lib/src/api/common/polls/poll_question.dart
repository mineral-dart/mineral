import 'package:mineral/src/api/common/partial_emoji.dart';

final class PollQuestion({
  required var String content,
  var PartialEmoji? emoji,
}) {
  Map<String, dynamic> toJson() {
    return {'text': content};
  }
}
