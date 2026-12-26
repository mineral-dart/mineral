import 'dart:async';

import 'package:mineral/api.dart';

/// Shared base for select-menu interaction contexts.
///
/// Provides the [messageId] and [channelId] fields shared by both guild and
/// private select interactions.
///
/// Concrete subclasses narrow the return type of [resolveMessage] to the
/// context-appropriate message interface ([PrivateMessage] or [GuildMessage])
/// via Dart's covariant return type mechanism.
///
/// `resolveChannel` is intentionally left to each subclass because the
/// guild variant exposes a generic `resolveChannel<T extends Channel>()`
/// signature that cannot share a non-generic abstract declaration.
abstract class SelectContextBase extends ComponentContextBase
    implements SelectContext {
  @override
  final Snowflake? messageId;
  @override
  final Snowflake? channelId;

  @override
  Snowflake? get guildId => null;

  @override
  Snowflake? get memberId => null;

  SelectContextBase({
    required super.id,
    required super.applicationId,
    required super.token,
    required super.version,
    required super.customId,
    required this.messageId,
    required this.channelId,
    required super.ctx,
    super.details,
  });

  /// Resolves the message that triggered this select interaction, if available.
  ///
  /// Returns [PrivateMessage] in [PrivateSelectContext] and [GuildMessage]
  /// in [GuildSelectContext].
  @override
  FutureOr<BaseMessage?> resolveMessage({bool force = false});

  @override
  Future<Member?> resolveMember({bool force = false}) async => null;
}
