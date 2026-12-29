import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';

final class MessageDeleteAuditLog extends AuditLog {
  final Snowflake messageId;
  final Snowflake? channelId;

  MessageDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.messageId,
    this.channelId,
  }) : super(AuditLogType.messageDelete, guildId, userId);
}

final class MessageBulkDeleteAuditLog extends AuditLog {
  final int count;
  final Snowflake? channelId;

  MessageBulkDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.count,
    this.channelId,
  }) : super(AuditLogType.messageBulkDelete, guildId, userId);
}

final class MessagePinAuditLog extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  final Snowflake messageId;
  final Snowflake? channelId;

  MessagePinAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.messageId,
    this.channelId,
  }) : super(AuditLogType.messagePin, guildId, userId);

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    final message = await _datastore.message.get<GuildMessage>(
      channelId!.value,
      messageId.value,
      force,
      guildId: guildId.value,
    );
    return message!;
  }
}

final class MessageUnpinAuditLog extends AuditLog {
  DataStoreContract get _datastore => ctx.datastore;

  final Snowflake messageId;
  final Snowflake? channelId;

  MessageUnpinAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.messageId,
    this.channelId,
  }) : super(AuditLogType.messageUnpin, guildId, userId);

  Future<GuildMessage> resolveMessage({bool force = false}) async {
    final message = await _datastore.message.get<GuildMessage>(
      channelId!.value,
      messageId.value,
      force,
      guildId: guildId.value,
    );
    return message!;
  }
}
