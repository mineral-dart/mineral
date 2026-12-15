import 'package:mineral/api.dart';

final class RuleExecution {
  final Snowflake ruleId;
  final Snowflake? channelId;
  final Snowflake? messageId;

  final Guild guild;
  final Member member;
  final Action action;
  final TriggerType triggerType;

  final String content;
  final String? matchedContent;
  final String? matchedKeyword;

  RuleExecution({
    required this.ruleId,
    required this.channelId,
    required this.messageId,
    required this.guild,
    required this.member,
    required this.action,
    required this.triggerType,
    required this.content,
    this.matchedContent,
    this.matchedKeyword,
  });
}
