# Rules of the public API

## Goal

The same verb behaves the same way on every entity, manager and context. Issue
#793.

## Parameters

- An id received by a method is an `Object`: a `String`, a `Snowflake` or an
  `int`. Another type throws an `ArgumentError`. An id given by Mineral is a
  `Snowflake`.
- `force` is `false` by default. `true` skips the cache and asks Discord.
- `reason` is always a named parameter.

## Reads and errors

- `get(id)` returns `T?`: `null` when Discord answers 404.
- `getOrFail(id)`, and a `resolve` whose type is not nullable, throw an
  `EntityNotFoundException`.
- A `resolve` whose type is nullable returns `null` when the entity is missing.
- Another HTTP error is thrown as an `HttpStatusException`.
- A mistake in the code of the bot, such as a missing intent, is a Dart `Error`.

## Edits

- When Discord answers an edit with the entity, the method returns the updated
  entity and the object in hand is not modified. A 204 answer stays `Future<void>`.

## Equality

- Two objects of the same entity are equal when they have the same type and the
  same id, whatever their other fields. A `Member` also compares its guild.
  `before == after` is always true in an update event: use `hasSameValues`.
- `hasSameValues` is true when the other object is equal and all its `values` are
  deeply equal: a list is ordered, except ids, permissions and flags, which are
  compared as sets. An object without an id, such as a `Color` or an embed, is
  equal to another when its `values` are.

## Contexts

- Building a context sends no request for the guild nor the channel. They are
  exposed as `guildId` and `channelId`, and read with `resolveGuild()` and
  `resolveChannel()`.
- Every context has `userId`, `guildId`, `channelId`, `resolveGuild()` and
  `resolveChannel()`. A `Guild*` context has a `member` and a non nullable
  `guildId`, a `Private*` context has a `user`. Both come from the payload.

## Events

- In an event, the guild is the first argument, then `before` and `after`, or the
  other entities. The class is the name of the `Event` value plus `Event`, and
  the method of `client.events` has the same name without the `guild` prefix.
- No event gives a `dynamic`: a list of mentionables is a `List<Object>`.

## Names

- A Discord server is a `guild` in every name and in the docs of the code.
  "Server" is only for an HTTP, gateway or Redis server.

## Libraries

- `contracts.dart` exports the contracts of the domain, without implementation.
- `services.dart` exports the implementations. `mineral.dart` re-exports only the
  ones that a bot builds itself, one by one.
