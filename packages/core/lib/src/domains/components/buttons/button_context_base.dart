import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

/// Shared base for button interaction contexts.
///
/// Holds the [channelId] and [messageId] that are common to both guild and
/// private button interactions, and provides the default [resolveChannel] /
/// [resolveMessage] implementations that return the more-specific sub-types
/// in concrete subclasses via covariant return types.
abstract class ButtonContextBase extends ComponentContextBase
    implements ButtonContext {
  DataStoreContract get _dataStore => ctx.datastore;

  @override
  final Snowflake channelId;
  @override
  final Snowflake messageId;

  /// The guild of the button, or `null` in a direct message.
  @override
  Snowflake? get guildId => null;

  @override
  Member? get member => null;

  ButtonContextBase({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.customId,
    required this.channelId,
    required this.messageId,
    required super.ctx,
    super.details,
  });

  Future<GuildChannel> resolveChannel({bool force = false}) async {
    final channel = await _dataStore.channel.get<GuildChannel>(
      channelId.value,
      force,
    );
    return channel!;
  }

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    final message = await _dataStore.message.get<GuildMessage>(
      channelId.value,
      messageId.value,
      force,
      guildId: guildId?.value,
    );
    return message!;
  }
}
