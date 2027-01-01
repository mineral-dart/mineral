import 'package:mineral/api.dart';

abstract class InteractionContract {
  DateTime get createdAt;

  /// Use to reply to the interaction.
  /// Usage:
  ///
  /// ```dart
  /// final interaction = await interaction.reply(
  ///   builder: MessageBuilder.text('Hello Mineral'),
  /// );
  /// ```
  Future<InteractionContract> reply({
    required MessageBuilder builder,
    bool ephemeral = false,
  });

  /// Replaces the message of the button, select menu or modal that triggered
  /// the interaction, in the 3 seconds it has to be answered.
  ///
  /// Discord refuses it for a command, and for a modal opened by a command.
  /// Use [editReply] to change the message again afterwards.
  ///
  /// ```dart
  /// await ctx.interaction.update(builder: MessageBuilder.text('Page 2'));
  /// ```
  Future<InteractionContract> update({required MessageBuilder builder});

  /// Replies with a question that only the user sees, and waits for their click
  /// on one of its two buttons.
  ///
  /// Returns `false` when they cancel or do not click before [timeout], at most
  /// 14 minutes. The question then stays without its buttons: use [editReply]
  /// to show the outcome.
  ///
  /// The wait is kept in memory: a restart of the bot ends it.
  /// ```dart
  /// final confirmed = await ctx.interaction.confirm(
  ///   builder: MessageBuilder.text('Ban this member?'),
  /// );
  /// if (confirmed) {
  ///   await member.ban();
  ///   await ctx.interaction.editReply(builder: MessageBuilder.text('Banned.'));
  /// }
  /// ```
  Future<bool> confirm({
    required MessageBuilder builder,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    Duration timeout = const Duration(minutes: 1),
  });

  /// Use to edit the reply to the interaction.
  /// Usage:
  ///
  /// ```dart
  /// final interaction = await interaction.editReply(
  ///   builder: MessageBuilder.text('New Hello Mineral'),
  /// );
  /// ```
  Future<InteractionContract> editReply({
    required MessageBuilder builder,
    bool ephemeral = false,
  });

  /// Use to delete the reply to the interaction. Need a reply to delete.
  /// Usage:
  ///
  /// ```dart
  /// await interaction.deleteReply();
  /// ```
  Future<void> deleteReply();

  /// Use to not reply to the interaction, prevent the 'This interaction failed' message.
  /// Usage:
  ///
  /// ```dart
  /// await interaction.noReply();
  /// ```
  Future<void> noReply({bool ephemeral = false});

  /// Use to follow up the interaction.
  /// Usage:
  ///
  /// ```dart
  /// final interaction = await interaction.followup(
  ///   builder: MessageBuilder.text('Hello Mineral'),
  /// );
  /// ```
  Future<InteractionContract> followup({
    required MessageBuilder builder,
    bool ephemeral = false,
  });

  /// Use to edit the follow up message.
  /// Usage:
  ///
  /// ```dart
  /// final interaction = await interaction.editFollowup(
  ///   builder: MessageBuilder.text('New Hello Mineral'),
  /// );
  /// ```
  Future<InteractionContract> editFollowup({
    required MessageBuilder builder,
    bool ephemeral = false,
  });

  /// Use to delete the follow up message.
  /// Usage:
  ///
  /// ```dart
  /// await interaction.deleteFollowup();
  /// ```
  Future<void> deleteFollowup();

  /// Defers the reply when the handler needs more than 3 seconds, then use
  /// [editReply] to send it.
  ///
  /// [ephemeral] decides who sees that reply. Discord does not allow changing
  /// it afterwards: [editReply] has no effect on it.
  ///
  /// ```dart
  /// await interaction.wait(ephemeral: false);
  /// await interaction.editReply(builder: MessageBuilder.text('Done'));
  /// ```
  Future<InteractionContract> wait({bool ephemeral = true});

  // TODO: Edit the documentation
  /// Use to send a modal to the interaction.
  ///
  /// Usage:
  /// ```dart
  /// final modal = ModalBuilder('unique_custom_id')
  ///   ..setTitle('Hello')
  ///   ..addTextInput(customId: 'hello', label: 'Hello', placeholder: 'World');
  ///
  /// await interaction.modal(modal);
  /// ```
  Future<void> modal(ModalBuilder modal);
}
