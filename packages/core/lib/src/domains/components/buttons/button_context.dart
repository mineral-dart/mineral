import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/components/component_context.dart';

abstract interface class ButtonContext implements ComponentContext {
  Snowflake get channelId;

  /// Message that holds the button.
  Snowflake get messageId;

  /// `null` in a private channel.
  Snowflake? get guildId;

  /// Member who clicked, `null` in a private channel.
  Member? get member;
}
