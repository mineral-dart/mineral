import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

enum MessageReactionType(final int value) {
  normal(0),
  burst(1),
}

abstract class BaseMessageReaction {
  Snowflake get channelId;

  Snowflake get userId;

  Snowflake get messageId;

  PartialEmoji get emoji;

  bool get isBurst;

  MessageReactionType get type;

  Future<T> resolveChannel<T extends Channel>({bool force = false});

  Future<T> resolveMessage<T extends BaseMessage>({bool force = false});
}

abstract interface class GuildMessageReaction extends BaseMessageReaction {
  Snowflake? get guildId;

  Future<Member?> resolveMember({bool force = false});
}

abstract interface class PrivateMessageReaction extends BaseMessageReaction {
  Future<User> resolveUser({bool force = false});
}

final class MessageReaction({
  required final EntityContext _ctx,
  @override required final Snowflake? guildId,
  @override required final Snowflake channelId,
  @override required final Snowflake userId,
  @override required final Snowflake messageId,
  @override required final PartialEmoji emoji,
  @override required final bool isBurst,
  @override required final MessageReactionType type,
}) implements GuildMessageReaction, PrivateMessageReaction {
  DataStoreContract get _datastore => _ctx.datastore;

  /// Get related [User]
  /// ```dart
  /// final user = await reaction.resolveUser();
  /// ```
  @override
  Future<User> resolveUser({bool force = false}) async {
    return _datastore.user
        .get(userId.value, force: force)
        .orNotFound('user', userId);
  }

  /// Get related [Member], `null` in a direct message
  /// ```dart
  /// final member = await reaction.resolveMember();
  /// ```
  @override
  Future<Member?> resolveMember({bool force = false}) async {
    final guildId = this.guildId;
    return guildId == null
        ? null
        : await _datastore.member.get(guildId, userId, force: force);
  }

  /// Get related [GuildVoiceChannel]
  /// ```dart
  /// final channel = await reaction.resolveChannel();
  /// ```
  @override
  Future<T> resolveChannel<T extends Channel>({bool force = false}) async {
    return _datastore.channel
        .get<T>(channelId.value, force: force)
        .orNotFound('channel', channelId);
  }

  /// Get related [Message]
  /// ```dart
  /// final message = await reaction.resolveMessage();
  /// ```
  @override
  Future<T> resolveMessage<T extends BaseMessage>({bool force = false}) async {
    return _datastore.message
        .get<T>(
          channelId.value,
          messageId.value,
          force: force,
          guildId: guildId?.value,
        )
        .orNotFound('message', messageId);
  }
}
