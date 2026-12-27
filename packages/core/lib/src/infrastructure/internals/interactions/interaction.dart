import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/pending_confirmations.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

/// Discord accepts the token of an interaction for 15 minutes.
const _maxConfirmation = Duration(minutes: 14);

final class Interaction implements InteractionContract {
  final String _token;
  final Snowflake _id;
  Snowflake? _followupId;

  final DataStoreContract _datastore;
  final RuntimeState _runtimeState;

  Snowflake get _botId =>
      _runtimeState.bot?.id ??
      (throw StateError(
        'Interaction created before bot identity was set by READY.',
      ));

  Interaction(
    this._token,
    this._id, {
    required DataStoreContract datastore,
    required RuntimeState runtimeState,
  }) : _datastore = datastore,
       _runtimeState = runtimeState;

  Snowflake get _followupMessageId =>
      _followupId ??
      (throw StateError(
        'No followup message was created for this interaction.',
      ));

  @override
  DateTime get createdAt => _id.createdAt;

  @override
  Future<InteractionContract> reply({
    required MessageBuilder builder,
    bool ephemeral = false,
  }) async {
    await _datastore.interaction.replyInteraction(
      _id,
      _token,
      builder,
      ephemeral,
    );

    return this;
  }

  @override
  Future<InteractionContract> update({required MessageBuilder builder}) async {
    await _datastore.interaction.updateMessage(_id, _token, builder);
    return this;
  }

  @override
  Future<bool> confirm({
    required MessageBuilder builder,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    Duration timeout = const Duration(minutes: 1),
  }) async {
    if (timeout > _maxConfirmation) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'must be at most ${_maxConfirmation.inMinutes} minutes',
      );
    }

    final confirmations = _runtimeState.confirmations;
    final answer = confirmations.open(_id);
    try {
      final question = builder.copy()
        ..addButtons([
          Button.success(
            confirmations.customId(_id, confirmed: true),
            label: confirmLabel,
          ),
          Button.secondary(
            confirmations.customId(_id, confirmed: false),
            label: cancelLabel,
          ),
        ]);
      await reply(builder: question, ephemeral: true);

      final click = await answer
          .then<ConfirmationClick?>((click) => click)
          .timeout(timeout, onTimeout: () => null);
      if (click == null) {
        await editReply(builder: builder, ephemeral: true).nullIfNotFound();
        return false;
      }

      await _datastore.interaction.updateMessage(
        click.interactionId,
        click.token,
        builder,
      );
      return click.confirmed;
    } finally {
      confirmations.close(_id);
    }
  }

  @override
  Future<InteractionContract> editReply({
    required MessageBuilder builder,
    bool ephemeral = false,
  }) async {
    await _datastore.interaction.editInteraction(
      _botId,
      _token,
      builder,
      ephemeral,
    );
    return this;
  }

  @override
  Future<void> deleteReply() async {
    await _datastore.interaction.deleteInteraction(_botId, _token);
  }

  @override
  Future<void> noReply({bool ephemeral = false}) async {
    await _datastore.interaction.noReplyInteraction(_id, _token, ephemeral);
  }

  @override
  Future<InteractionContract> followup({
    required MessageBuilder builder,
    bool ephemeral = false,
  }) async {
    _followupId = await _datastore.interaction.createFollowup(
      _botId,
      _token,
      builder,
      ephemeral,
    );
    return this;
  }

  @override
  Future<InteractionContract> editFollowup({
    required MessageBuilder builder,
    bool ephemeral = false,
  }) async {
    await _datastore.interaction.editFollowup(
      _botId,
      _token,
      _followupMessageId,
      builder,
      ephemeral,
    );
    return this;
  }

  @override
  Future<void> deleteFollowup() async {
    await _datastore.interaction.deleteFollowup(
      _botId,
      _token,
      _followupMessageId,
    );
  }

  @override
  Future<InteractionContract> wait({bool ephemeral = true}) async {
    await _datastore.interaction.waitInteraction(
      _id,
      _token,
      ephemeral: ephemeral,
    );
    return this;
  }

  @override
  Future<void> modal(ModalBuilder modal) async {
    await _datastore.interaction.sendModal(_id, _token, modal);
  }
}
