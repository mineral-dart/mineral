import 'package:mineral/src/api/common/partial_emoji.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';

final class PollAnswer({required var String content, var PartialEmoji? emoji}) {
  Map<String, dynamic> toJson() {
    return {
      'poll_media': {
        'type': 'text',
        'text': content,
        ...?Helper.createOrNull(
          field: emoji,
          fn: () => {
            'emoji': {'id': emoji?.id, 'name': emoji?.name},
          },
        ),
      },
    };
  }
}
