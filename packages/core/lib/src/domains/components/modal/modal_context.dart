import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/domains/components/component_context.dart';

abstract interface class ModalContext implements ComponentContext {
  /// `null` in a private channel.
  Snowflake? get guildId;

  /// Member who submitted the modal, `null` in a private channel.
  Member? get member;
}
