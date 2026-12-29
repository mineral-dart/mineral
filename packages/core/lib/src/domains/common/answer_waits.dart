import 'package:mineral/src/api/common/components/custom_id_pattern.dart';
import 'package:mineral/src/api/common/intent.dart';
import 'package:mineral/src/api/common/message.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/components/buttons/button_context.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';
import 'package:mineral/src/domains/components/selects/select_context.dart';
import 'package:mineral/src/domains/components/selects/select_context_base.dart';

/// A choice in a select menu: the interaction to answer, and what the user
/// picked.
typedef SelectAnswer<T> = ({SelectContext ctx, List<T> values});

/// A choice as the select listener reads it, before its values are typed.
typedef ReceivedSelect = ({SelectContextBase ctx, List<dynamic> values});

/// Lets a handler wait for what the user does next.
///
/// The waits are kept in memory: a restart of the bot ends them.
mixin AnswerWaits {
  static const _defaultTimeout = Duration(minutes: 1);

  EntityContext get ctx;

  InteractionDetails get details;

  /// Waits for the next message of the user in this channel.
  ///
  /// Returns `null` after [timeout]. A message that [where] refuses is skipped.
  /// With [fromAnyone], the message of any other member is taken too, never the
  /// one of a bot.
  ///
  /// The handlers of `guildMessageCreate` still receive the message. When
  /// several handlers wait for it, the most recent one gets it.
  ///
  /// It needs `Intent.guildMessages`, or `Intent.directMessages` in a direct
  /// message, and throws a [StateError] without it. Without
  /// `Intent.messageContent`, the content is empty in a guild.
  ///
  /// Answer the interaction first, Discord gives 3 seconds to do it. The reply
  /// can be edited during 15 minutes.
  /// ```dart
  /// await ctx.interaction.reply(
  ///   builder: MessageBuilder.text('What is the name of the event?'),
  /// );
  /// final name = await ctx.waitForMessage();
  /// if (name == null) {
  ///   return;
  /// }
  /// ```
  Future<BaseMessage?> waitForMessage({
    bool Function(BaseMessage message)? where,
    bool fromAnyone = false,
    Duration timeout = _defaultTimeout,
  }) {
    final (name, intent) = details.guildId == null
        ? ('directMessages', Intent.directMessages)
        : ('guildMessages', Intent.guildMessages);
    if (ctx.wss.config.intent & intent == 0) {
      throw StateError('No message can arrive: Intent.$name is missing.');
    }

    return ctx.runtimeState.waits.open<BaseMessage>(
      (message) =>
          message.channelId == details.channelId &&
          (fromAnyone || message.authorId == details.userId) &&
          (where == null || where(message)),
      timeout: timeout,
    );
  }

  /// Waits for the user to click on a button, or on an item of an overflow
  /// menu, whose custom id matches [customId].
  ///
  /// Returns `null` after [timeout]. With [fromAnyone], the click of any other
  /// member is taken too.
  ///
  /// The click goes to this wait only: the registered `InteractiveButton` and
  /// the handlers of the click events do not receive it. Answer it with the
  /// `interaction` of the returned context.
  /// ```dart
  /// final click = await ctx.waitForButton('setup:{choice}');
  /// await click?.interaction.update(builder: MessageBuilder.text('Saved.'));
  /// ```
  Future<ButtonContext?> waitForButton(
    String customId, {
    bool fromAnyone = false,
    Duration timeout = _defaultTimeout,
  }) {
    final pattern = CustomIdPattern(customId);
    return ctx.runtimeState.waits.open<ButtonContextBase>(
      (click) =>
          pattern.matches(click.customId) &&
          (fromAnyone || click.details.userId == details.userId),
      timeout: timeout,
    );
  }

  /// Waits for the user to choose in a select menu whose custom id matches
  /// [customId].
  ///
  /// Returns `null` after [timeout]. With [fromAnyone], the choice of any other
  /// member is taken too.
  ///
  /// [T] is `String` for a text menu, `Member` or `User` for a user menu, `Role`
  /// or `GuildChannel`. Another type throws a [TypeError] when the user
  /// chooses.
  ///
  /// The choice goes to this wait only, like the click of [waitForButton].
  /// ```dart
  /// final choice = await ctx.waitForSelect<Role>('setup:role');
  /// if (choice != null) {
  ///   await choice.ctx.interaction.update(
  ///     builder: MessageBuilder.text('Role: ${choice.values.single.name}'),
  ///   );
  /// }
  /// ```
  Future<SelectAnswer<T>?> waitForSelect<T extends Object>(
    String customId, {
    bool fromAnyone = false,
    Duration timeout = _defaultTimeout,
  }) async {
    final pattern = CustomIdPattern(customId);
    final choice = await ctx.runtimeState.waits.open<ReceivedSelect>(
      (choice) =>
          pattern.matches(choice.ctx.customId) &&
          (fromAnyone || choice.ctx.details.userId == details.userId),
      timeout: timeout,
    );
    if (choice == null) {
      return null;
    }
    return (ctx: choice.ctx, values: List<T>.from(choice.values.nonNulls));
  }
}
