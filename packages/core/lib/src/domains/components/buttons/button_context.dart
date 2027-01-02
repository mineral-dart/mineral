import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/components/component_context.dart';

abstract interface class ButtonContext implements ComponentContext {
  @override
  Snowflake get channelId;

  /// Message that holds the button.
  Snowflake get messageId;

  /// Reads the message that holds the button, `null` when it is missing.
  Future<BaseMessage?> resolveMessage({bool force = false});
}
