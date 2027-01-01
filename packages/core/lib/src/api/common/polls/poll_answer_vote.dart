import 'package:mineral/api.dart';

final class PollAnswerVote<T extends Message>({
  required var int id,
  required var List<User> voters,
  required var T message,
  var Guild? guild,
});
