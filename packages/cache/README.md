# Cache

The cache package provides a straightforward and effective solution for cache management in Mineral applications. By externalizing application consumption, it helps improve performance and optimize resources, thus offering a better user experience.

![icons technologies](https://skillicons.dev/icons?i=discord,dart,redis, )

## Introduction

Caching plays a crucial role in many applications by offering a temporary and decoupled storage solution from the core of the project. It helps optimize performance by reducing response times and limiting calls to external resources such as databases or APIs.

## Features

- **In-Memory Cache** — stores data directly in memory, providing fast response times for accessing data already loaded into the cache.
- **Redis Cache** — distributed caching with sub-second TTL precision via `SET … PX`.

## Installation

```yaml
dependencies:
  mineral_cache: ^3.0.0
```

Then run `dart pub get`.

## Usage

```dart
final client = ClientBuilder()
  .setIntent(Intent.allNonPrivileged)
  .setCache(MemoryProvider.new)
  .build();
```

### Redis

```dart
.setCache(RedisProvider.fromEnvironment)
```

| Env key          | Required | Description                                              |
| ---------------- | -------- | -------------------------------------------------------- |
| `REDIS_HOST`     | yes      | Redis host.                                              |
| `REDIS_PORT`     | yes      | Redis port.                                              |
| `REDIS_PASSWORD` | no       | Sent with `AUTH` after connecting. Leave unset for a Redis without auth. |
| `REDIS_TLS`      | no       | `true` connects over TLS with certificate validation (default `false`). |
| `REDIS_DB`       | no       | Database index selected with `SELECT` after connecting (default `0`). |
| `REDIS_KEY_PREFIX` | no     | Prefix added to every key (default `mineral:`).          |

Programmatically: `RedisProvider(host: ..., port: ..., password: ..., tls: true, db: 1, keyPrefix: 'my-bot:')`.

Every key is stored under the prefix, so the Redis database can be shared with other applications. Give each bot its own prefix when several bots share a database. The prefix cannot be empty.

`clear()` takes one command whatever the number of keys: it gives the next keys a new generation (`<prefix><generation>:<key>`), and the old keys are deleted in the background with `SCAN` and `UNLINK` (Redis 4 or later).

Both providers accept an optional `logger:`; without one they use the container logger, or stay silent if none is bound yet.

`setCache` accepts an optional `config:` to customize the runtime behavior:

```dart
.setCache(MemoryProvider.new, config: CacheConfig.defaults())   // default
.setCache(MemoryProvider.new, config: CacheConfig.legacy())     // pre-v5
.setCache(MemoryProvider.new, config: CacheConfig(
  ttlPolicy: CacheTtlPolicy.defaults().override({
    'users/': const Duration(minutes: 15),
  }),
  sweeperInterval: const Duration(seconds: 30),
))
```

## Storage

`RedisStorage` keeps in Redis what `client.scheduler` and `client.guildStore` save, so a scheduled task still runs after the container is replaced. It reads the same variables as the cache:

```dart
final client = ClientBuilder()
  .setCache(RedisProvider.fromEnvironment)
  .setStorage(RedisStorage.fromEnvironment)
  .build();
```

- The entries are the fields of one hash, `storage:<prefix>`. The clearing of the cache never deletes it.
- Several bots on one database each need their own `REDIS_KEY_PREFIX`, or they share their scheduled tasks.
- Turn on the persistence of Redis (RDB or AOF), and do not use an `allkeys-*` eviction policy: it can delete the storage.
- The connection is opened again when it is lost. A command sent while Redis is down throws.

## Shards in several processes

When the shards of the bot run in several processes (`ClientBuilder.setShards`), each process needs its own cache prefix: it deletes the other keys under its prefix. The storage and the identify limiter keep the shared one:

```dart
final client = ClientBuilder()
  .setShards(
    total: 4,
    ids: [0, 1],
    identifyLimiter: RedisIdentifyLimiter.fromEnvironment,
  )
  .setCache((env) => RedisProvider.fromEnvironment(env, keyPrefix: 'bot:0:'))
  .setStorage(RedisStorage.fromEnvironment)
  .build();
```

`RedisIdentifyLimiter` makes the shards of all the processes start their sessions one after the other, as Discord requires.

## Cache strategy

`CacheConfig.defaults()` is applied automatically when `setCache(provider)` is called without a config. It enables four behaviors:

| Flag                   | Default               | What it does                                                                 |
| ---------------------- | --------------------- | ---------------------------------------------------------------------------- |
| `ttlPolicy`            | `CacheTtlPolicy.defaults()` | Prefix/segment rules, the first match wins. See below.                 |
| `clearOnReady`         | `true`                | Clears the cache on the first `READY` to discard data stale during downtime. |
| `invalidationEnabled`  | `true`                | Routes `cache.invalidate(...)` calls inside packet listeners to `cache.remove(...)`. |
| `sweeperInterval`      | `1 minute`            | In-memory provider sweeps expired entries on this cadence (`Duration.zero` disables it). |
| `staggerClearMs`       | `500`                 | Random delay applied before `clearOnReady` runs, to spread reconnect storms across shards. |

### TTL policy defaults

| Key family           | Example                          | TTL        |
| -------------------- | -------------------------------- | ---------- |
| `ref:…`              | `ref:guild/123/assets`           | never      |
| `voice_states/…`     | `voice_states/guild/1/members/2` | 5 minutes  |
| `…/members/…`        | `guild/1/members/2`              | 30 minutes |
| `…/roles/…`          | `guild/1/roles/9`                | 4 hours    |
| `…/emojis/…`         | `guild/1/emojis/9`               | 12 hours   |
| `…/stickers/…`       | `guild/1/stickers/9`             | 12 hours   |
| `…/messages/…`       | `channels/1/messages/2`          | 10 minutes |
| `guild/…`            | `guild/123`                      | 4 hours    |
| `channels/…`         | `channels/456`                   | 2 hours    |
| `users/…`            | `users/789`                      | 1 hour     |
| `threads/…`          | `threads/100`                    | 2 hours    |
| `messages/…`         | `messages/200/embeds/uid`        | 10 minutes |
| `invites/…`          | `invites/abc123`                 | 1 hour     |
| `webhooks/…`         | `webhooks/300`                   | 1 hour     |
| anything else        |                                  | 1 hour     |

Custom rules win over defaults via `CacheTtlPolicy.override({'users/': Duration(minutes: 15)})`.

### Opting out

To preserve the pre-TTL behavior (entries live forever, no automatic invalidation):

```dart
.setCache(MemoryProvider.new, config: CacheConfig.legacy())
```

Custom `CacheProviderContract` implementations must accept the `{Duration? ttl}` named optional on `put` / `putMany`.
