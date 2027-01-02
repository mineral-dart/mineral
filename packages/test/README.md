# Mineral Test

`mineral_test` is the official testing toolkit for [Mineral](https://github.com/mineral-dart/core) bots. It boots an in-memory bot — **no WebSocket, no HTTP** — and gives you a recorder, simulators, builders, matchers, and a fluent DSL so you can assert on what your bot _does_, not how it does it.

[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/mineral-dart/core)
[![Discord](https://img.shields.io/badge/Discord-7289DA?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/fH9UQDMZSn)

---

## Install

```yaml
dev_dependencies:
  mineral_test: ^0.1.0
  test: ^1.28.0
```

`mineral_test` uses the internals of `mineral`, so each of its releases accepts one minor version of `mineral`: `0.1.0` works with `mineral` 5.5.

---

## Quick start

```dart
import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

// The command your bot registers in production.
final class PingCommand implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('pong'));
  }

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('ping')
    ..setDescription('Replies pong')
    ..setHandle(handle);
}

void main() {
  late TestBot bot;

  setUp(() async => bot = await TestBot.create());
  tearDown(() => bot.dispose());

  test('replies with pong', () async {
    bot.client.register<PingCommand>(PingCommand.new);

    await bot.simulateCommand('ping', invokedBy: TestUserBuilder().build());

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'pong')),
    );
  });
}
```

That's the whole loop: **register → simulate → assert**.

---

## Concepts

### TestBot

`TestBot.create()` boots the real Mineral object graph on a fresh IoC scope: event listener, command and component managers, packet listener, marshaller, datastore and kernel are the production classes. Only the HTTP client and the gateway are replaced. Every side-effect a handler produces (sending messages, banning members, assigning roles) flows through a recording HTTP client and shows up under `bot.actions`.

Always call `bot.dispose()` in `tearDown` — it restores the previous global IoC container.

When a handler throws, the error goes to `bot.errors`. Read it in the tests that expect one: `bot.dispose()` throws `UnreadHandlerErrors` for the errors nobody read.

`TestBot.create(intents: Intent.guildMessages)` gives the bot the intents it has in production. Simulating an event whose intent is missing throws a `StateError`. Every intent is on by default.

### Registering your bot

`bot.client` is a real Mineral `Client`. Register commands, events and components on it with the code you use in `main()`:

```dart
bot.client
  ..register<PingCommand>(PingCommand.new)       // CommandDeclaration
  ..register<WelcomeEvent>(WelcomeEvent.new)     // GuildMemberAddEvent, ...
  ..register<FeedbackModal>(FeedbackModal.new);  // GuildModalSubmitEvent, ...

bot.client.events.guild.memberAdd((guild, member) async { /* ... */ });
```

The handlers receive real `Member`, `Guild` and context objects, so the test covers the code that runs in production.

### Lightweight listeners

When a test does not need Mineral entities, subclass one of the framework-agnostic listeners instead. They receive the test payloads (`TestMember`, `TestGuild`, ...) directly:

- `OnCommandListener` — slash command (`command` getter)
- `OnButtonListener` — button click (`customId` getter)
- `OnModalSubmitListener` — modal submission (`customId` getter)
- `OnMemberJoinListener` — member join

```dart
final class PingListener extends OnCommandListener {
  @override
  String get command => 'ping';

  @override
  Future<void> handle(CommandInvocation invocation) async {
    await TestInteractionResponder.reply(
      interactionId: invocation.interactionId,
      token: invocation.token,
      content: 'pong',
    );
  }
}
```

Register with `bot.events.register(PingListener())`. A simulator runs the real handlers first, then the matching lightweight listeners.

### Builders

Construct test payloads fluently:

```dart
final user = TestUserBuilder()
  .withUsername('alice')
  .asBot()
  .build();

final guild = TestGuildBuilder()
  .withName('Mineral HQ')
  .build();

final role = TestRoleBuilder()
  .withName('Moderator')
  .ofGuild(guild)
  .withPermissions([Permission.banMembers, Permission.kickMembers])
  .build();

final member = TestMemberBuilder()
  .ofGuild(guild)
  .withUser(user)
  .withRole(role)
  .build();

final channel = TestChannelBuilder()
  .ofGuild(guild)
  .withName('general')
  .build();
```

Every builder generates a snowflake-shaped id when you don't supply one.

### Simulators

Each simulator builds the gateway payload Discord would send, pushes it through Mineral's packet pipeline and returns once every handler it triggered has finished, or waits for an answer.

```dart
await bot.simulateCommand('echo',
    options: {'message': 'hi'}, invokedBy: user, in_: guild);

await bot.simulateCommand('mod.ban',            // sub-command path
    options: {'user': target, 'reason': 'spam'}, invokedBy: user, in_: guild);

final choices = await bot.simulateAutocomplete('city',
    option: 'name', typed: 'par', invokedBy: user, in_: guild);

await bot.simulateButton('vote_yes', clickedBy: user, in_: guild);

await bot.simulateSelect('ticket:category',
    selectedBy: user, values: ['billing'], in_: guild);

await bot.simulateModalSubmit('feedback',
    submittedBy: user, fields: {'comment': 'nice'}, in_: guild);

await bot.simulateMessage('hello', from: user, in_: guild);

await bot.simulateMemberJoin(member: member, guild: guild);

await bot.simulateGateway('GUILD_MEMBER_REMOVE', rawPayload); // any event
```

A handler that waits with `ctx.waitForMessage`, `ctx.waitForButton`, `ctx.waitForSelect` or `interaction.confirm` goes on with the next simulation:

```dart
await bot.simulateCommand('setup', invokedBy: user, in_: guild);
await bot.simulateMessage('My event', from: user, in_: guild);
await bot.simulateButton('setup:ok', clickedBy: user, in_: guild);
```

With `in_:` the interaction happens in that guild (`GuildCommandContext`, `GuildButtonContext`, ...). Without it, it happens in a DM with the bot (`GlobalCommandContext`, `PrivateButtonContext`, ...). Pass `channel:` to choose the channel; a default one is provided otherwise.

`simulateCommand`, `simulateButton`, `simulateSelect` and `simulateModalSubmit` throw a `StateError` when no handler and no lightweight listener takes the interaction, so a typo in a name or a missing `in_:` fails the test. `simulateAutocomplete` does the same when the option has no `onAutocomplete`.

`simulateAutocomplete` returns the choices sent to Discord. The list is empty when a guard refuses the member, or when the function throws: the error is then in `bot.errors`.

The `values` of `simulateSelect` are all `String` (text menu), all `TestUser` or `TestMember` (user menu), all `TestRole` or all `TestChannel`. The component type and the `resolved` data follow from them; an empty or mixed list throws an `ArgumentError`.

In a guild, `ctx.member.permissions` is computed like Discord does: the guild owner and the members with an `administrator` role have every permission, the others have the roles they were built with (see `withPermissions`) plus the role whose id is the guild id, if seeded. `member.fetchPermissions()` answers the same.

Every simulator takes `locale:` (`'en-US'` by default) and `entitlements:` (raw maps, none by default) to put in the interaction.

Option values can be `String`, `int`, `double`, `bool`, or a `TestUser`, `TestMember`, `TestChannel` or `TestRole`, which the handler receives resolved.

Handler exceptions don't crash the test — they're captured in `bot.errors` as `HandlerError(error, stackTrace, commandName/customId/eventName)`. They are collected through Mineral's own error hooks (`onCommandError`, `onEventError`, `onComponentError`), so a bot that overrides those hooks receives the errors itself. A command whose context or options cannot be built is captured there too. Any other payload Mineral cannot process (an unknown guild in `simulateGateway`, for instance) makes the simulator throw a `StateError`.

### Recorders

Everything observable lives under `bot.actions`:

| Property             | Type                                          |
| -------------------- | --------------------------------------------- |
| `sentMessages`       | `List<SentMessage>`                           |
| `interactionReplies` | `List<InteractionReply>`                      |
| `modals`             | `List<ModalShown>`                            |
| `bans`               | `List<MemberBanned>`                          |
| `unbans`             | `List<MemberUnbanned>`                        |
| `kicks`              | `List<MemberKicked>`                          |
| `memberEdits`        | `List<MemberEdited>`                          |
| `roleAssignments`    | `List<RoleAssigned>`                          |
| `roleRemovals`       | `List<RoleRemoved>`                           |
| `messageEdits`       | `List<MessageEdited>`                         |
| `messageDeletions`   | `List<MessageDeleted>`                        |
| `channelCreations`   | `List<ChannelCreated>`                        |
| `channelUpdates`     | `List<ChannelUpdated>`                        |
| `channelDeletions`   | `List<ChannelDeleted>`                        |
| `channelPermissionChanges` | `List<ChannelPermissionChange>` (`ChannelPermissionSet` or `ChannelPermissionRemoved`) |
| `threadMemberChanges` | `List<ThreadMemberChange>` (`ThreadMemberAdded` or `ThreadMemberRemoved`) |
| `all`                | every `RecordedAction` in chronological order |

`interactionReplies` holds the reply, its deferral (`wait()`, with a `null` content), its edits (`editReply`) and the followups, in the order the handler produced them. A reply that edits the message of a component (`UPDATE_MESSAGE`) has `isUpdate` set.

A bulk ban records one `MemberBanned` per id and a bulk message deletion one `MessageDeleted` per message.

### Matchers

Each recorder has a paired matcher; every field is optional and accepts either a literal or a `Matcher`:

```dart
expect(bot.actions.sentMessages,
    contains(isMessageSent(channelId: channel.id, content: 'hello')));

expect(bot.actions.sentMessages,
    contains(isMessageSent(content: contains('hello'))));

expect(bot.actions.interactionReplies,
    contains(isInteractionReplied(content: 'pong', ephemeral: false)));

expect(bot.actions.bans,
    contains(isMemberBanned(memberId: target.id, reason: 'spam')));

expect(bot.actions.roleAssignments,
    contains(isRoleAssigned(memberId: member.id, roleId: role.id)));

expect(bot.actions.modals,
    contains(isModalShown(customId: 'feedback', title: 'Tell us more')));
```

```dart
expect(bot.actions.kicks, contains(isMemberKicked(memberId: target.id)));

expect(bot.actions.channelCreations,
    contains(isChannelCreated(name: 'ticket-42', parentId: category.id)));
```

Available matchers: `isMessageSent`, `isInteractionReplied`, `isModalShown`, `isMemberBanned`, `isMemberUnbanned`, `isMemberKicked`, `isRoleAssigned`, `isRoleRemoved`, `isChannelCreated`, `isChannelDeleted`.

### Data store

Handlers fetch guilds, members, roles, channels and users through Mineral's datastore. Those REST calls are answered from the seeded state; an id that was never seeded answers `404`, as Discord would. The simulators provide what they are given (the invoking user and its member, the guild, a channel), so most tests only seed what they assert on:

```dart
bot.dataStore.seed(
  guilds: [guild],
  roles: [memberRole],
  members: [member],
);

await bot.simulateMemberJoin(member: member, guild: guild);

final updated = bot.dataStore.member(member.id, in_: guild);
expect(updated.roles, contains(memberRole));
```

The store auto-applies recorded actions: a `RoleAssigned` adds the role to the seeded member, `MemberBanned` or `MemberKicked` removes them, a `MemberEdited` updates their nickname, flags, mute, deafen and exclusion, etc. It only shows what the test seeded, not what a simulator provided on its own.

```dart
await bot.simulateCommand('exclude', options: {'user': member}, invokedBy: user, in_: guild);

expect(bot.dataStore.member(member.id, in_: guild).isExcluded, isTrue);
expect(bot.actions.memberEdits.single.reason, 'spam');
```

Channels follow the same rule. `guild.channels.create(...)` answers a complete channel with a generated id and keeps it, so `channel.send(...)` is recorded and a later `GET` finds it; an edit is merged into it, a deletion or a `ChannelDeleted` removes it, and the permission overwrites set or removed stay on it. `GET /guilds/{id}/bans` lists the bans still in force, `404` (code `10026`) for a user that is not banned.

### Fluent DSL

For the common register-then-assert flow:

```dart
await bot.whenCommand('ping')
    .invokedBy(user)
    .expectReply(content: 'pong');

await bot.whenButton('vote_yes')
    .clickedBy(user)
    .expectModal(customId: 'feedback');

await bot.whenSelect('ticket:category')
    .withValues(['billing'])
    .selectedBy(user)
    .expectReply(content: contains('billing'));

await bot.whenModalSubmit('feedback')
    .withFields({'comment': 'great'})
    .submittedBy(user)
    .expectReply(content: contains('thanks'));

await bot.whenMemberJoins(guild)
    .forMember(member)
    .expectRoleAssigned(roleId: memberRole.id);
```

---

## Examples

[`test/real_handlers_test.dart`](test/real_handlers_test.dart) drives commands, events, buttons and modals written with Mineral's own API. [`example/`](example/) holds lightweight listeners and matching tests:

- **ping_command** — simple replies, option parsing, error capture
- **welcome_listener** — sending a message into a channel on member join
- **auto_role_listener** — assigning a role on join, asserting both the action and the resulting store state
- **mod_command** — authorization, ephemeral replies, banning members
- **poll_buttons** — button → modal → reply flow
