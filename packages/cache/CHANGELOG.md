## 4.0.0

- **Breaking:** require `mineral` 6.0 (#793)

## 3.1.0

- Require Dart 3.14 and `mineral` 5.5 (#816)
- `RedisProvider` opens its connection again when it is lost, and each command
  has a timeout. It used to fail until the bot restarted (#776)
- A `keyPrefix` of `RedisProvider` that does not end with `:` gets one, so that
  `bot1` no longer clears the keys of `bot10`. The cache starts empty once for
  these bots. The storage keeps its keys (#783)
- Add `RedisStorage`, to keep the scheduled tasks and the guild settings in Redis
  (#762)
- Add `RedisIdentifyLimiter`, for the shards that run in several processes (#768)
- `RedisStorage.fromEnvironment` and `RedisIdentifyLimiter.fromEnvironment` take a
  `keyPrefix` (#783)
- `RedisProvider.clear` takes one command, the old keys are deleted in the
  background with `UNLINK`, which needs Redis 4 or later (#763)
- `MemoryProvider` copies its values without JSON: a read or a write of a member
  takes about 1.5 µs instead of 6 (#784)

## 3.0.0

- **Breaking:** `RedisProvider` stores every key under a prefix (`keyPrefix`,
  `REDIS_KEY_PREFIX`, default `mineral:`) and `clear()` deletes only those keys
  with `SCAN` + `DEL` instead of `FLUSHDB`, which wiped the whole database on
  the first `READY`. Keys written by earlier versions have no prefix: they are
  no longer read or cleared, delete them once by hand (#551)
- Add `db` to `RedisProvider` (`REDIS_DB`), sent as `SELECT` after connecting
- `RedisProvider.length()` counts the keys under the prefix with `SCAN`
- Add `RedisTransport`, the seam `RedisProvider` talks to Redis through

- `RedisProvider.putMany` with a TTL pipelines its `SET … PX` commands instead
  of awaiting each one

- `MemoryProvider` and `RedisProvider` accept an optional `logger` and no
  longer throw when used before the client is built
- Add `tls` to `RedisProvider` (`REDIS_TLS` env key), using `connectSecure`
- Require `redis` `^4.1.0`, the first version whose `connectSecure` validates
  the server certificate
- `RedisProvider.fromEnvironment` no longer requires `REDIS_PASSWORD`; without
  it the provider connects without `AUTH` (#552)

## 2.0.0

- Enhance Redis provider
- Clear Redis password from memory after authentication
- Apply TTL eviction in `MemoryProvider`
- Honor TTL in `RedisProvider` via `SET … PX`
- Upgrade `mineral` dependency to `^5.0.0`

## 1.2.0

- Create release candidate from core

## 1.1.0-dev.1

- upgrade `core` dependency

## 1.0.0-dev.3

- Change contracts according to `core`
- Change `core` version

## 1.0.0-dev.2

- Move package to src folder
- Add `memory` import namespace
- Add `redis` import namespace
- Change absolute file imports to core namespaces

## 1.0.0-dev.1

- Add some changes

## 1.0.0

- Initial version.
