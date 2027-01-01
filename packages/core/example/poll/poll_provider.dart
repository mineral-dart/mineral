import 'package:mineral/api.dart';

import 'poll_command.dart';
import 'vote_buttons.dart';

final class PollProvider(final Client _client) extends Provider {
  this {
    _client
      ..register<PollCommand>(PollCommand.new)
      ..register<VoteYesButton>(VoteYesButton.new)
      ..register<VoteNoButton>(VoteNoButton.new)
      ..register<PollResultsButton>(PollResultsButton.new);
  }
}
