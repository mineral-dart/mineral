import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';

/// The page a [Paginator] has to load.
final class PageRequest {
  /// The index of the page, from 0.
  final int page;

  /// The value given to [Paginator.open], `null` without one.
  final String? argument;

  const PageRequest(this.page, {this.argument});
}

/// A page of a [Paginator]: its message, without the buttons.
final class PaginatedMessage {
  final MessageBuilder builder;

  /// Whether another page follows this one.
  final bool hasNext;

  const PaginatedMessage(this.builder, {required this.hasNext});
}

/// A message read page by page with two buttons.
///
/// Everything it needs is in the custom id of its buttons: a list opened before
/// a restart of the bot still works after it.
///
/// ```dart
/// final class Warnings extends Paginator {
///   @override
///   String get name => 'warnings';
///
///   @override
///   Future<PaginatedMessage> load(PageRequest request) async {
///     final rows = await db.warnings(
///       memberId: request.argument!,
///       offset: request.page * 10,
///       limit: 11,
///     );
///     return PaginatedMessage(
///       MessageBuilder.text(rows.take(10).join('\n')),
///       hasNext: rows.length > 10,
///     );
///   }
/// }
///
/// client.register(Warnings.new);
///
/// await ctx.interaction.reply(
///   builder: await Warnings().open(
///     ownerId: ctx.member.id,
///     argument: target.id.value,
///   ),
/// );
/// ```
abstract class Paginator implements InteractiveButton {
  static const _none = '-';

  /// What makes the buttons of this paginator different from the others. It
  /// starts their custom id, and must not change while old lists are in use.
  String get name;

  /// Loads a page. On a click, Discord waits 3 seconds for it.
  FutureOr<PaginatedMessage> load(PageRequest request);

  String get previousLabel => '◀';

  String get nextLabel => '▶';

  /// The answer to a user who did not open the list. Only they see it.
  MessageBuilder get refusal =>
      MessageBuilder.text('Only the person who opened this list can use it.');

  late final CustomIdPattern _pattern = CustomIdPattern(
    '$name:{owner}:{argument}:{page}',
  );

  @override
  String get customId => _pattern.pattern;

  /// Loads the first page, with its buttons.
  ///
  /// Only [ownerId] can change the page, or everyone without it. [argument] is
  /// given back to [load] for every page. It cannot contain `:`, `{` or `}`, and
  /// is limited by the 100 characters of a custom id.
  Future<MessageBuilder> open({Snowflake? ownerId, String? argument}) =>
      _render(ownerId?.value, PageRequest(0, argument: argument));

  /// A button that replaces its message with the first page, for everyone.
  @override
  Button build() => _button(null, const PageRequest(0), name, disabled: false);

  @override
  Future<void> handle(ButtonContext ctx) async {
    final params = _pattern.parse(ctx.customId);
    final owner = _optional(params.require('owner'));
    final userId = (ctx as InteractionDetailsMixin).details.userId;
    if (owner != null && owner != userId.value) {
      await ctx.interaction.reply(builder: refusal, ephemeral: true);
      return;
    }

    final request = PageRequest(
      params.require('page'),
      argument: _optional(params.require('argument')),
    );
    await ctx.interaction.update(builder: await _render(owner, request));
  }

  Future<MessageBuilder> _render(String? owner, PageRequest request) async {
    final PaginatedMessage(:builder, :hasNext) = await load(request);
    if (request.page == 0 && !hasNext) {
      return builder;
    }

    PageRequest at(int page) => PageRequest(page, argument: request.argument);
    return builder.copy()..addButtons([
      _button(
        owner,
        at(request.page - 1),
        previousLabel,
        disabled: request.page == 0,
      ),
      _button(owner, at(request.page + 1), nextLabel, disabled: !hasNext),
    ]);
  }

  Button _button(
    String? owner,
    PageRequest request,
    String label, {
    required bool disabled,
  }) => Button.secondary(
    _pattern.build({
      'owner': owner ?? _none,
      'argument': request.argument ?? _none,
      'page': request.page,
    }),
    label: label,
    disabled: disabled,
  );

  static String? _optional(String value) => value == _none ? null : value;
}
