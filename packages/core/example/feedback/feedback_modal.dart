import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/events.dart';

final class FeedbackModal extends GuildModalSubmitEvent with Logger {
  @override
  String? get customId => 'submit_feedback';

  @override
  Future<void> handle(GuildModalContext ctx, ModalValues values) async {
    final subject = values.get<String>('subject') ?? '(no subject)';
    final body = values.get<String>('body') ?? '';
    final email = values.get<String>('email');

    logger.info(
      'Feedback from ${ctx.member.username}: [$subject] $body'
      '${email != null && email.isNotEmpty ? ' (reply to: $email)' : ''}',
    );

    await ctx.interaction.reply(
      builder: MessageBuilder.text(
        '✅ Thanks for your feedback on **$subject**! The team will review it shortly.',
      ),
      ephemeral: true,
    );
  }
}
