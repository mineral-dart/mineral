import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

/// Shared base for button interaction contexts.
///
/// Holds the [channelId] and [messageId] that are common to both guild and
/// private button interactions, and provides the default [resolveChannel] /
/// [resolveMessage] implementations that return the more-specific sub-types
/// in concrete subclasses via covariant return types.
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
}) extends ComponentContextBase implements ButtonContext {
  DataStoreContract get _dataStore => ctx.datastore;

  /// The guild of the button, or `null` in a direct message.
  @override
  Snowflake? get guildId => null;

  @override
  Member? get member => null;

  Future<GuildChannel> resolveChannel({bool force = false}) async {
    return _dataStore.channel
        .get<GuildChannel>(channelId.value, force: force)
        .orNotFound('channel', channelId);
  }

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    return _dataStore.message
        .get<GuildMessage>(
          channelId.value,
          messageId.value,
          force: force,
          guildId: guildId?.value,
        )
        .orNotFound('message', messageId);
  }
}
