import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

final class MessageDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake messageId,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.messageDelete, guildId, userId);
}

final class MessageBulkDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final int count,
  final Snowflake? channelId,
}) extends AuditLog {
  this : super(.messageBulkDelete, guildId, userId);
}

final class MessagePinAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake messageId,
  final Snowflake? channelId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(.messagePin, guildId, userId);

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    final channelId = this.channelId;
    final message = channelId == null
        ? null
        : await _datastore.message.get<GuildMessage>(
            channelId.value,
            messageId.value,
            force: force,
            guildId: guildId.value,
          );
    return message ?? (throw EntityNotFoundException('message', messageId));
  }
}

final class MessageUnpinAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake messageId,
  final Snowflake? channelId,
}) extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  this : super(.messageUnpin, guildId, userId);

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    final channelId = this.channelId;
    final message = channelId == null
        ? null
        : await _datastore.message.get<GuildMessage>(
            channelId.value,
            messageId.value,
            force: force,
            guildId: guildId.value,
          );
    return message ?? (throw EntityNotFoundException('message', messageId));
  }
}
