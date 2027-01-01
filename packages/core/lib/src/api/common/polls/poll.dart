import 'package:mineral/src/api/common/polls/poll_answer.dart';
import 'package:mineral/src/api/common/polls/poll_layout.dart';
import 'package:mineral/src/api/common/polls/poll_question.dart';
import 'package:mineral/src/api/common/snowflake.dart';

final class Poll({
  required final PollQuestion question,
  required final List<PollAnswer> answers,
  required final Duration? expireAt,
  required final bool isAllowMultiple,
  final Snowflake? messageId,
  final PollLayout layout = PollLayout.initial,
});
