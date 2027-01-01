import 'package:mineral/api.dart';

import 'feedback_button.dart';
import 'feedback_command.dart';
import 'feedback_modal.dart';

final class FeedbackProvider(final Client _client) extends Provider {
  this {
    _client
      ..register<FeedbackCommand>(FeedbackCommand.new)
      ..register<FeedbackButton>(FeedbackButton.new)
      ..register<FeedbackModal>(FeedbackModal.new);
  }
}
