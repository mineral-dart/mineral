# Shards in several processes

## Goal

A bot splits its shards between processes. Each event reaches one process, and
what must happen once for the whole bot happens once.

## Context

Issue #748. One process opens every shard. With two replicas, each one receives
every event, and the bot answers twice.

What Discord imposes:

- Two shards with the same `shard_id % max_concurrency` cannot identify within 5
  seconds of each other, whatever the process. Discord refuses the second one
  with an *Invalid Session*.
- The events of a guild go to the shard `(guild_id >> 22) % total`. The events
  without a guild (direct messages, entitlements) go to shard 0.
- Every session must use the same total for this routing to hold.

## Invariants

- A process opens the shards it was given, and no other. [test]
- The total is written by the user and is the same everywhere: the number that
  Discord recommends can change between the start of two processes. [type]
- Invalid ids stop `setShards`: none, negative, not below the total. [test]
- With a shared limiter, two shards of one key never identify within 5 seconds
  of each other. This holds at startup and after a lost session. [test]
- Global commands are registered by the process of shard 0. [test]
- A saved task runs in one process. [test]
- A bot that does not call `setShards` behaves as before. [test]

## Out of scope

- Choosing the shards of a process, or moving them while the bot runs. The user
  gives them, from the index of the pod for example.
- Messages between processes.
- Sharing the global states, the interactive waits and the bot presence.

## Design

```dart
ClientBuilder()
    .setShards(
      total: 4,
      ids: [0, 1],
      identifyLimiter: RedisIdentifyLimiter.fromEnvironment,
    )
    .setCache((env) => RedisProvider.fromEnvironment(env, keyPrefix: 'bot:0:'))
    .setStorage(RedisStorage.fromEnvironment);
```

**Identify limit.** A shard asks `IdentifyLimiterContract.acquire(key)` before it
opens a connection that starts a session. A resumed session does not count. The
default limiter only knows its own process. `RedisIdentifyLimiter`, in
`mineral_cache`, takes a key that Redis deletes after 6 seconds
(`SET NX PX`), so a process that dies holds nothing. The margin of one second is
for the connections that take longer than others: the shard identifies once it
is connected. When the limiter fails after startup,
the shard connects anyway: a refused IDENTIFY is tried again, a shard that waits
for Redis is offline.

**Scheduled tasks.** A task saves the first shard of the process that created
it. It runs in the process that has this shard, modulo the total, so a task is
kept when the total changes. A task saved without a shard belongs to shard 0.
Before it runs a task, a process checks that another one did not cancel or
replace it. The other design, an atomic claim, needs every process to read the
storage in a loop to see the tasks of the others.

**Recurring jobs.** `every` and `daily` run in the process of shard 0, or in each
one with `everyProcess: true`, for a job on the guilds in the cache.

**Global states.** They are Dart objects in memory, so each process has its own.
What must be shared goes in the storage. `client.isPrimary` tells whether the
process has shard 0, for the work that a provider does once.

**Cache.** Each process receives the events of its own guilds, so each has its
own cache, with its own key prefix. `RedisProvider.fromEnvironment` takes the
prefix as an argument, because the storage and the limiter keep the shared one.

## Acceptance

1. A process with shards 1 and 3 of 4 opens these two, with `[1, 4]` and
   `[3, 4]`.
2. Two orchestrators with one limiter identify the shards of one key 5 seconds
   apart, also after an invalid session.
3. A resumed session does not wait for the limiter.
4. A limiter that fails after startup does not keep a shard offline.
5. A process without shard 0 registers no global command.
6. With one storage, a task runs in the process that created it, once.
7. A task cancelled by another process does not run.
8. A task of a removed process runs in another one after the total changes.
9. `every` and `daily` run in the process of shard 0 by default.
10. A request for a guild of another process throws and names the shard.
11. Two `RedisIdentifyLimiter` on a real Redis give one key once per window.
12. `build()` refuses `setShards` with `receiveInteractionsOverHttp`.

## Risks

- Stop every process before the total changes. While two totals run at once, a
  guild is served twice and a task can run twice.
- The limit of 1000 IDENTIFY per day is shared by all the processes, and nobody
  counts it for them.
