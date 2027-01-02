import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/events/contracts/private_events.dart';
import 'package:mineral/src/domains/events/event_bucket.dart';

final class PrivateBucket(final EventBucket _events) {
  void messageCreate(FutureOr<void> Function(PrivateMessage message) handle) =>
      _events.make(
        .privateMessageCreate,
        (PrivateMessageCreateArgs p) => handle(p.message),
      );

  void messageUpdate(
    FutureOr<void> Function(PrivateMessage? before, PrivateMessage after)
    handle,
  ) => _events.make(
    .privateMessageUpdate,
    (PrivateMessageUpdateArgs p) => handle(p.before, p.after),
  );

  void messageDelete(
    FutureOr<void> Function(
      PrivateChannel channel,
      Snowflake messageId,
      Message? message,
    )
    handle,
  ) => _events.make(
    .privateMessageDelete,
    (PrivateMessageDeleteArgs p) => handle(p.channel, p.messageId, p.message),
  );

  void channelCreate(FutureOr<void> Function(PrivateChannel channel) handle) =>
      _events.make(
        .privateChannelCreate,
        (PrivateChannelCreateArgs p) => handle(p.channel),
      );

  void channelPinsUpdate(
    FutureOr<void> Function(PrivateChannel channel) handle,
  ) => _events.make(
    .privateChannelPinsUpdate,
    (PrivateChannelPinsUpdateArgs p) => handle(p.channel),
  );

  void buttonClick(
    FutureOr<void> Function(PrivateButtonContext ctx) handle, {
    String? customId,
  }) => _events.make(
    .privateButtonClick,
    (PrivateButtonClickArgs p) => handle(p.ctx),
    customId: customId,
  );

  void modalSubmit(
    FutureOr<void> Function(PrivateModalContext ctx, ModalValues data) handle, {
    String? customId,
  }) => _events.make(
    .privateModalSubmit,
    (PrivateModalSubmitArgs p) => handle(p.ctx, p.data),
    customId: customId,
  );

  void userSelect(
    FutureOr<void> Function(PrivateSelectContext ctx, List<User> users)
    handle, {
    String? customId,
  }) => _events.make(
    .privateUserSelect,
    (PrivateUserSelectArgs p) => handle(p.ctx, p.users),
    customId: customId,
  );

  void mentionableSelect(
    FutureOr<void> Function(PrivateSelectContext ctx, List<User> mentionables)
    handle, {
    String? customId,
  }) => _events.make(
    .privateMentionableSelect,
    (PrivateMentionableSelectArgs p) => handle(p.ctx, p.mentionables),
    customId: customId,
  );

  void textSelect(
    FutureOr<void> Function(PrivateSelectContext ctx, List<String> values)
    handle, {
    String? customId,
  }) => _events.make(
    .privateTextSelect,
    (PrivateTextSelectArgs p) => handle(p.ctx, p.values),
    customId: customId,
  );

  void messageReactionAdd(
    FutureOr<void> Function(MessageReaction reaction) handle,
  ) => _events.make(
    .privateMessageReactionAdd,
    (PrivateMessageReactionAddArgs p) => handle(p.reaction),
  );

  void messageReactionRemove(
    FutureOr<void> Function(MessageReaction reaction) handle,
  ) => _events.make(
    .privateMessageReactionRemove,
    (PrivateMessageReactionRemoveArgs p) => handle(p.reaction),
  );

  void messageReactionRemoveAll(
    FutureOr<void> Function(PrivateChannel channel, Message message) handle,
  ) => _events.make(
    .privateMessageReactionRemoveAll,
    (PrivateMessageReactionRemoveAllArgs p) => handle(p.channel, p.message),
  );

  void messageReactionRemoveEmoji(
    FutureOr<void> Function(
      PrivateChannel channel,
      Message message,
      PartialEmoji emoji,
    )
    handle,
  ) => _events.make(
    .privateMessageReactionRemoveEmoji,
    (PrivateMessageReactionRemoveEmojiArgs p) =>
        handle(p.channel, p.message, p.emoji),
  );

  void pollVoteAdd(
    FutureOr<void> Function(PollAnswerVote<Message> answer, User user) handle,
  ) => _events.make(
    .privatePollVoteAdd,
    (PrivatePollVoteAddArgs p) => handle(p.answer, p.user),
  );

  void pollVoteRemove(
    FutureOr<void> Function(PollAnswerVote<Message> answer, User user) handle,
  ) => _events.make(
    .privatePollVoteRemove,
    (PrivatePollVoteRemoveArgs p) => handle(p.answer, p.user),
  );
}
