import 'package:mineral/src/api/common/partial_emoji.dart';
import 'package:mineral/src/api/common/polls/poll.dart';
import 'package:mineral/src/api/common/polls/poll_answer.dart';
import 'package:mineral/src/api/common/polls/poll_layout.dart';
import 'package:mineral/src/api/common/polls/poll_question.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/serializer.dart';

final class PollSerializer implements SerializerContract<Poll> {
  final MarshallerContract _marshaller;

  PollSerializer(this._marshaller);

  @override
  Future<Map<String, dynamic>> normalize(Map<String, dynamic> json) async {
    final payload = {
      'message_id': json['message_id'],
      'question_text': (json['question'] as Map<String, dynamic>)['text'],
      'answers': List.from(json['answers'] as Iterable<dynamic>).map((element) {
        final media =
            (element as Map<String, dynamic>)['poll_media']
                as Map<String, dynamic>?;
        return {'text': media?['text'], 'emoji': media?['emoji']};
      }).toList(),
      'expiry': json['expiry'],
      'allow_multiselect': json['allow_multiselect'],
      'layout_type': json['layout_type'],
    };

    final messageId = json['message_id'];
    if (messageId is String) {
      final cacheKey = _marshaller.cacheKey.poll(messageId);
      await _marshaller.cache?.put(cacheKey, payload);
    }

    return payload;
  }

  @override
  Poll serialize(Map<String, dynamic> json) {
    return Poll(
      messageId: Snowflake.nullable(json['message_id'] as String?),
      question: PollQuestion(content: json['question_text'] as String),
      answers: List.from(json['answers'] as Iterable<dynamic>).map((element) {
        final el = element as Map<String, dynamic>;
        return PollAnswer(
          content: el['text'] as String,
          emoji: Helper.createOrNull(
            field: el['emoji'],
            fn: () {
              final emoji = el['emoji'];
              if (emoji is Map<String, dynamic>) {
                return PartialEmoji(
                  Snowflake.nullable(emoji['id']),
                  emoji['name'] as String? ?? '',
                  emoji['animated'] as bool? ?? false,
                );
              }
              return PartialEmoji.fromUnicode(emoji as String);
            },
          ),
        );
      }).toList(),
      expireAt: Helper.createOrNull(
        field: json['expiry'],
        fn: () =>
            DateTime.parse(json['expiry'] as String).difference(DateTime.now()),
      ),
      isAllowMultiple: json['allow_multiselect'] as bool,
      layout: findInEnum(
        PollLayout.values,
        json['layout_type'] ?? PollLayout.initial.value,
        orElse: PollLayout.unknown,
      ),
    );
  }

  @override
  Map<String, dynamic> deserialize(Poll poll) {
    final answers = poll.answers.map((element) {
      return element.toJson();
    }).toList();

    return {
      'message_id': poll.messageId?.value,
      'question': poll.question.toJson(),
      'question_text': poll.question.content,
      'answers': answers,
      if (poll.expireAt != null) 'duration': _durationInHours(poll.expireAt!),
      'allow_multiselect': poll.isAllowMultiple,
      'layout_type': poll.layout.value,
    };
  }

  int _durationInHours(Duration duration) {
    final hours = duration.inHours;
    return hours < 1 ? 1 : hours;
  }
}
