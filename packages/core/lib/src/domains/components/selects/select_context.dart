import 'dart:async';

import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/components/component_context.dart';

abstract interface class SelectContext implements ComponentContext {
  Snowflake? get channelId;

  /// Message that holds the select menu.
  Snowflake? get messageId;

  /// `null` in a private channel.
  Snowflake? get guildId;

  /// Member who made the selection, `null` in a private channel.
  Snowflake? get memberId;

  FutureOr<BaseMessage?> resolveMessage({bool force = false});

  /// Returns `null` in a private channel.
  Future<Member?> resolveMember({bool force = false});
}
