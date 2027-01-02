import 'package:mineral/api.dart';

/// Shared base for button interaction contexts.
///
/// Holds the [channelId] and [messageId] that are common to both guild and
/// private button interactions.
abstract class ButtonContextBase({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  @override required final Snowflake channelId,
  @override required final Snowflake messageId,
  required super.ctx,
  super.details,
}) extends ComponentContextBase implements ButtonContext;
