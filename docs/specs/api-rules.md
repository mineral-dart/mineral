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
