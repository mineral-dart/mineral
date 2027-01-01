import 'package:mineral/api.dart';

final class RuleExecution({
  required final Snowflake ruleId,
  required final Snowflake? channelId,
  required final Snowflake? messageId,
  required final Guild guild,
  required final Member member,
  required final Action action,
  required final TriggerType triggerType,
  required final String content,
  final String? matchedContent,
  final String? matchedKeyword,
});
