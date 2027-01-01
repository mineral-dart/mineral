import 'dart:async';

import '../payloads/test_payloads.dart';

/// Marker interface for test-friendly bot listeners.
///
/// Real Mineral listeners extend `ListenableEvent` and receive fully
/// constructed domain types (`Member`, `Guild`, ...). Materializing those
/// types in a test requires every Discord field — overkill for unit-style
/// tests of bot behaviour.
///
/// This package provides lightweight equivalents (see [TestBotListener]
/// subclasses) that accept the test payloads ([TestMember], [TestGuild], ...)
/// directly. Behaviour that depends on the [DataStoreContract]
/// (sending messages, banning members, assigning roles) goes through the
/// IoC-resolved data store, so the recording HTTP client still observes it.
abstract interface class TestBotListener {
  String get name;
}

/// Listener invoked when a member joins a guild.
abstract class OnMemberJoinListener implements TestBotListener {
  @override
  String get name => 'guildMemberAdd';

  FutureOr<void> handle(TestMember member, TestGuild guild);
}

/// Listener invoked when a slash command (or sub-command path) is dispatched.
abstract class OnCommandListener implements TestBotListener {
  /// Command path, e.g. `'ping'` or `'mod.ban'`.
  String get command;

  @override
  String get name => 'command:$command';

  FutureOr<void> handle(CommandInvocation invocation);
}

/// Listener invoked when a button matching [customId] is clicked.
abstract class OnButtonListener implements TestBotListener {
  String get customId;

  @override
  String get name => 'button:$customId';

  FutureOr<void> handle(ButtonClick click);
}

/// Listener invoked when a modal matching [customId] is submitted.
abstract class OnModalSubmitListener implements TestBotListener {
  String get customId;

  @override
  String get name => 'modal:$customId';

  FutureOr<void> handle(ModalSubmission submission);
}

/// Test-friendly view of a slash command invocation.
final class const CommandInvocation({
  required final String command,
  required final Map<String, Object?> options,
  required final TestUser invokedBy,
  required final TestGuild? guild,

  /// Synthetic interaction id — useful for asserting that replies are tied
  /// to this invocation.
  required final String interactionId,

  /// Synthetic interaction token used by replies.
  required final String token,
});

/// Test-friendly view of a button click.
final class const ButtonClick({
  required final String customId,
  required final TestUser clickedBy,
  required final TestGuild? guild,
  required final String interactionId,
  required final String token,
});

/// Test-friendly view of a modal submission.
final class const ModalSubmission({
  required final String customId,
  required final Map<String, String> fields,
  required final TestUser submittedBy,
  required final TestGuild? guild,
  required final String interactionId,
  required final String token,
});
