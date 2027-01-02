## 0.1.0

- Add `TestBot.simulateAutocomplete`, which returns the choices of an option.
  The answer is an `AutocompleteAnswer`, no longer an `InteractionReply`
- `bot.dispose` throws `UnreadHandlerErrors` when a handler threw and the test
  never read `bot.errors` (#789)
- `TestBot.create(intents: ...)` sets the intents of the bot, all of them by
  default. Simulating an event whose intent is missing throws (#789)
- Add `TestBot.simulateMessage`, for a handler that waits for a message (#766)
- Require Dart 3.14 (#816)
- Require `mineral` 5.5. Each minor release of `mineral` needs its own release of
  `mineral_test`
- Add `TestBot.simulateConfirmation` to answer `interaction.confirm`
- Simulated commands carry the chosen users, members, roles and channels in
  `data.resolved`, like Discord
- Simulators run the bot's real handlers. `TestBot` boots the production
  Mineral graph and feeds each simulated event through the packet pipeline, so
  commands, event classes and components registered on `bot.client` are
  invoked with real `Member`, `Guild` and context objects (#554)
- Add `TestBot.client`, `TestBot.simulateGateway`, a `channel:` parameter on
  the interaction simulators and `users:` on `dataStore.seed`
- REST `GET` calls for guilds, members, roles, channels and users are answered
  from the seeded data; an unknown id answers `404`
- `TestBot.simulateGateway` no longer reports a failure for a packet whose event
  has no handler, because `mineral` now skips it
- `member.edit`, `member.exclude`, `member.unExclude` and the other methods that
  change a member work in a test. They threw on every call. They show up in
  `bot.actions.memberEdits` and update the seeded member, which now exposes
  `isExcluded`, `excludedUntil`, `isMuted`, `isDeafened` and `flags`
- Rename the builders to `TestUserBuilder`, `TestGuildBuilder`,
  `TestRoleBuilder`, `TestChannelBuilder` and `TestMemberBuilder`.
  `ChannelBuilder` and `MemberBuilder` clashed with `package:mineral/api.dart`.
  The old names remain as deprecated aliases
- Record kicks, lifted bans, bulk bans, bulk message deletions, channel
  creations, edits and deletions, permission overwrites and thread members.
  `guild.channels.create` no longer throws in a test
- Add `TestBot.simulateSelect` and `whenSelect` for the select menus
- Compute the permissions of the invoking member from the seeded roles, with
  `TestRoleBuilder.withPermissions`
- Add `locale:` and `entitlements:` to the interaction simulators
- `UserBuilder`, `GuildBuilder`, `RoleBuilder`, `ChannelBuilder` and `MemberBuilder` are
  gone: write `TestUserBuilder`, `TestGuildBuilder`, `TestRoleBuilder`,
  `TestChannelBuilder` and `TestMemberBuilder`, and drop the `hide` on the import
  (#863)

## 0.1.0-dev.1

- Initial skeleton: `TestBot` and `TestKernel` for in-memory bot bootstrapping
  without WebSocket or HTTP connections.
