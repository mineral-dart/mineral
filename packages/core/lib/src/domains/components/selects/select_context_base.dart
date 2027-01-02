import 'package:mineral/api.dart';

/// Shared base for select-menu interaction contexts.
///
/// Provides the [messageId] and [channelId] fields shared by both guild and
/// private select interactions. Concrete subclasses narrow the return type of
/// [resolveMessage] to [GuildMessage] or [PrivateMessage].
abstract class SelectContextBase({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  @override required final Snowflake? messageId,
  @override required final Snowflake? channelId,
  required super.ctx,
  super.details,
}) extends ComponentContextBase implements SelectContext;
