import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/domains/components/component_context.dart';

abstract interface class SelectContext implements ComponentContext {
  /// Message that holds the select menu.
  Snowflake? get messageId;

  /// Reads the message that holds the select menu, `null` when it is missing.
  Future<BaseMessage?> resolveMessage({bool force = false});
}
