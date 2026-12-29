# Mineral

Mineral is a Dart framework for building Discord bots. It handles the Discord gateway, REST API, and interaction routing so you can focus on your bot's logic.

Everything is organized around **providers**; isolated modules that register commands, events, and components. Each feature lives in its own class, making bots easy to grow and maintain across a team.

[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/mineral-dart/core)
[![Discord](https://img.shields.io/badge/Discord-7289DA?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/fH9UQDMZSn)

---

## Install

```yaml
dependencies:
  mineral: ^5.4.0
```

---

## Quick start

**1. Add your bot token**

```dotenv
# .env, next to pubspec.yaml
TOKEN=your-bot-token
```

**2. Create a provider**

`MyCommand` and `OnMemberJoin` are defined under [Features](#features).

```dart
// my_provider.dart
import 'package:mineral/api.dart';

final class MyProvider extends Provider {
  final Client _client;

  MyProvider(this._client) {
    _client
      ..register<MyCommand>(MyCommand.new)
      ..register<OnMemberJoin>(OnMemberJoin.new);
  }
}
```

**3. Register and start**

```dart
// main.dart
import 'package:mineral/api.dart';

void main() async {
  final client = ClientBuilder()
    .setIntent(Intent.allNonPrivileged)
    .registerProvider(MyProvider.new)
    .build();

  await client.run();
}
```

`OnMemberJoin` needs the privileged *Server Members* intent: enable it in the Discord developer portal and pass `Intent.allNonPrivileged | Intent.guildMembers`.

---

## Environment

Variables are read from the process environment, then from `.env.<DART_ENV>`, or `.env` when that file does not exist. A setter on `ClientBuilder` wins over the variable, except for `DISCORD_WS_ENCODING`, which wins over `setEncoder`.

| Variable                   | Required                | Default       | Setter                      |
| -------------------------- | ----------------------- | ------------- | --------------------------- |
| `TOKEN`                    | unless `setToken` is used  | none       | `setToken`                  |
| `INTENT`                   | unless `setIntent` is used | none       | `setIntent`                 |
| `LOG_LEVEL`                | no                      | `INFO`        | none                        |
| `DART_ENV`                 | no                      | `development` | none                        |
| `DISCORD_REST_API_VERSION` | no                      | `10`          | `setDiscordRestHttpVersion` |
| `DISCORD_WS_VERSION`       | no                      | `10`          | `setDiscordWssVersion`      |
| `DISCORD_WS_ENCODING`      | no                      | `json`        | `setEncoder`                |

- `LOG_LEVEL`: `TRACE`, `FATAL`, `ERROR`, `WARN` or `INFO`.
- `DART_ENV`: `development` or `production`. Only the process environment counts, a value in a `.env` file is ignored.
- `DISCORD_WS_ENCODING`: `json` or `etf`.

---

## Interactions over HTTP

A bot that only has commands and components can run without a gateway connection. Discord then sends each interaction to the bot over HTTP:

```dart
final client = ClientBuilder()
  .receiveInteractionsOverHttp(port: 8080)
  .registerProvider(MyProvider.new)
  .build();

await client.run();
```

Place the port behind a proxy that has a certificate. While the bot runs, save the public address as *Interactions Endpoint URL* in the Discord developer portal. Mineral checks the signature of each request.

`INTENT` is not needed. No other event arrives, and a cache cannot be used.

---

## Shards in several processes

One process opens every shard by default. `setShards` gives each process its own shards, so each event is handled once:

```dart
final index = int.parse(Platform.environment['PROCESS_INDEX']!);

final client = ClientBuilder()
  .setShards(
    total: 4,
    ids: [index * 2, index * 2 + 1],
    identifyLimiter: RedisIdentifyLimiter.fromEnvironment,
  )
  .setCache((env) => RedisProvider.fromEnvironment(env, keyPrefix: 'bot:$index:'))
  .setStorage(RedisStorage.fromEnvironment)
  .build();
```

The Redis classes come from `mineral_cache`.

- `total` is the same in every process. Stop them all before it changes.
- The limiter holds the limit of Discord on new sessions across the processes. Without it, start them one after the other.
- Global commands, `scheduler.every`, `scheduler.daily` and direct messages are handled by the process of shard 0. For your own work that must happen once, check `client.isPrimary`.
- A task saved with `scheduler.at` or `scheduler.after` runs in the process that created it.
- Each process has its own cache, global states and presence. Share data through the storage.

---

## Features

### Events

React to anything happening on your Discord server — member joins, message creation, voice state changes, and more. Each event is a dedicated class with a typed `handle()` method.

```dart
import 'package:mineral/api.dart';
import 'package:mineral/events.dart';

final class OnMemberJoin extends GuildMemberAddEvent {
  @override
  Future<void> handle(Member member, Guild guild) async {
    final channel = await guild.channels.resolveSystemChannel();
    await channel?.send(MessageBuilder.text('Welcome, ${member.username}!'));
  }
}
```

### Commands

Slash commands are declared as classes. Each command defines its name, description, and options via `build()`, and handles the interaction in `handle()`. Sub-commands are supported out of the box.

```dart
import 'package:mineral/api.dart';

final class MyCommand implements CommandDeclaration {
  Future<void> handle(GuildCommandContext ctx, CommandOptions options) async {
    final target = options.require<String>('message');
    await ctx.interaction.reply(builder: MessageBuilder.text(target));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('say')
      ..setDescription('Repeat a message')
      ..addOption(Option.string(name: 'message', description: 'Text to repeat', required: true))
      ..setHandle(handle);
  }
}
```

### Buttons & Modals

Interactive components (buttons, modals, select menus) are bound to a `customId`. Mineral routes the interaction to the right handler automatically — no manual dispatch needed.

```dart
import 'package:mineral/api.dart';
import 'package:mineral/events.dart';

final class MyButton extends GuildButtonClickEvent {
  @override
  String? get customId => 'my_button';

  @override
  Future<void> handle(GuildButtonContext ctx) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('Clicked!'));
  }
}
```

A `customId` can carry parameters. Declare the pattern once, build the id of each button from it, and read the values back in the handler:

```dart
import 'package:mineral/api.dart';
import 'package:mineral/events.dart';

final closeTicket = CustomIdPattern('ticket:close:{ticketId}');

Button closeButton(Snowflake ticketId) =>
    Button.danger(closeTicket.build({'ticketId': ticketId}), label: 'Close');

final class CloseTicket extends GuildButtonClickEvent {
  @override
  String? get customId => closeTicket.pattern;

  @override
  Future<void> handle(GuildButtonContext ctx) async {
    final ticketId = closeTicket.parse(ctx.customId).require<Snowflake>('ticketId');

    await ctx.interaction.reply(builder: MessageBuilder.text('Closed $ticketId'));
  }
}
```

### Global State

Share data across your entire bot without passing dependencies manually. Register a state once, read it anywhere via the `State` mixin.

```dart
import 'package:mineral/api.dart';
import 'package:mineral/container.dart'; // State

abstract interface class CounterContract implements GlobalState<int> {
  void increment();
}

final class Counter implements CounterContract {
  int _count = 0;

  @override
  int get state => _count;

  @override
  void increment() => _count++;
}

// Register
client.register<CounterContract>(Counter.new);

// Use (in any handler with the State mixin)
state.read<CounterContract>().increment();
```

---

## Examples

See the [`example/`](example/) directory for complete working bots:

- **welcome** — member join event + button
- **feedback** — slash command + button + modal flow
- **poll** — sub-commands + vote buttons + global state
