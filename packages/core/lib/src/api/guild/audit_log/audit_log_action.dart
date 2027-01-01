import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

abstract interface class AuditLogChange<B, A> {
  B get before;

  A get after;
}

abstract class AuditLogActionContract(
  var AuditLogType type,
  var Snowflake guildId,
  var Snowflake? userId, {
  required final EntityContext ctx,
}) {
  DataStoreContract get _datastore => ctx.datastore;

  Future<Guild> resolveServer() =>
      _datastore.guild.get(guildId.value, force: true);
}

final class UnknownAuditLogAction({
  required Snowflake guildId,
  required Snowflake? userId,
  required EntityContext ctx,
  AuditLogType type = .unknown,
}) extends AuditLog {
  this : super(type, guildId, userId, ctx: ctx);
}
