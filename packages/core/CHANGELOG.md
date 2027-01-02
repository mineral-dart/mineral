# 5.5.0

Minor release on top of 5.4.0. A bot can receive its interactions over HTTP, run
its shards in several processes, and wait for an answer inside a handler. It also
keeps working when its network, or its cache, goes away.

This release also changes the API, although it is a minor one: `dart pub upgrade`
installs it with `mineral: ^5.4.0`, and your code may no longer compile. Read
"Before you upgrade" first. The rules behind these changes are in
`docs/specs/api-rules.md` of the repository.

## Before you upgrade

- Dart 3.14 or later is required, instead of 3.9. With an older Dart, `dart pub`
  keeps 5.4.0 (#816).
- After a network failure, a shard reconnects without a limit. It used to stop
  the bot after 10 attempts, about six minutes. `ClientBuilder.setReconnection`
  sets a limit (#778).
- The event of a select menu is emitted before its registered component runs,
  as for the buttons and the modals (#780).
- The guards of a command also run for its autocomplete. A guard of your own that
  counts the uses must let `interaction.isAutocomplete` through (#775).
- `WebhookType`, `InviteType`, `GuildScheduledEventStatus`,
  `GuildScheduledEventEntityType` and `GuildScheduledEventPrivacyLevel` have an
  `unknown` value: a `switch` without a default must handle it (#781).
- Classes that implement an interface of the framework, test fakes for instance,
  must add its new members: `RolePartContract.getMany` (#785) and
  `InteractiveComponentManagerContract.onComponentFailure` (#780).
  `ShardingConfigContract.maxReconnectAttempts` can be `null` (#778).

The API changes:

- `reason` is always named. `ChannelMethods` and the `delete` and `update` of the
  data store took it by position (#793):
  `methods.setName('general', null)` becomes `methods.setName('general')`.
- `channel.resolveGuild()` reads the cache first, like every other `resolve`.
  Pass `force: true` to ask Discord (#793).
- `force` is a named parameter of `client.rest`, `false` by default (#793):
  `client.rest.user.get(id, false)` becomes `client.rest.user.get(id)`.
- A method takes an id as an `Object`: `String`, `Snowflake` or `int`. Your calls
  do not change, `id.value` is no longer needed. A class that implements a part
  of the data store, a test fake for instance, must accept `Object` (#793).
- `Snowflake.nullable` throws an `ArgumentError` for a value that is not an id. It
  used to return `null` (#793).
- The analyzer reports a `!` or a `?.` on a `Snowflake` that cannot be `null`:
  remove it (#793).
- A `get` by id returns `null` when Discord answers 404, on every manager and on
  every part of `client.rest`. `bans.get`, `templates.getByCode`,
  `soundboardSounds.get`, `monetization.getSubscription` and
  `fetchStageInstance` used to throw, and now have a nullable type (#793).
- Any other HTTP error is thrown as an `HttpStatusException` (#793).
- `getOrFail`, and a `resolve` whose type is not nullable, throw an
  `EntityNotFoundException` with the `entity` and its `id`. Replace
  `on StateError` with `on EntityNotFoundException` (#793).
- An `update` of `client.rest` and `createPrivateChannel` return a non-null type
  (#793).
- The `resolve` methods of `MessageReaction`, `VoiceState`, `Member` and
  `AuditLogAction` read the cache first. Pass `force: true` to ask Discord (#793).
- `ctx.guild` and `ctx.channel` are gone from the command and autocomplete
  contexts. They cost up to two requests before the handler (#779):
  `ctx.guild` becomes `await ctx.resolveGuild()`, `ctx.channel` becomes
  `await ctx.resolveChannel<GuildTextChannel>()`, `ctx.guild.id` becomes
  `ctx.guildId` and `ctx.channel?.id` becomes `ctx.channelId`.
- `AutocompleteContext` takes a `ctx` parameter: only code that builds one, in a
  test for instance, changes (#779).
- The API says "guild", as Discord does, and no longer "server":
  `resolveServer()` becomes `resolveGuild()`, and `fetchForServer` of
  `client.rest` becomes `fetchForGuild`. For a class that implements
  `CommandInteractionManagerContract`, `registerServer` becomes `registerGuild`.
- The guards of a class that extends the event of a button, a modal or a select
  menu now run before its `handle`. They were ignored. `client.register` throws an
  `ArgumentError` for any other class that is not a component and implements
  `Guarded` (#830).
- A modal gives its fields as `ModalValues`, whatever they are. `InteractiveModal`,
  `GuildModalSubmitEvent`, `PrivateModalSubmitEvent` and `modalSubmit` lose their
  type parameter (#832): `GuildModalSubmitEvent<Map<String, String>>` becomes
  `GuildModalSubmitEvent`, and `data['subject']` becomes
  `values.get<String>('subject')`. Use `require` for a field that must be there,
  and `list<Member>('reviewers')` for several choices. `toMap()` gives the old map.
- The select menus of a modal leave out the entities Discord does not know. The
  lists used to hold `null` (#832).
- `voiceMove` is emitted only when a member goes from one voice channel to another,
  and its `before` is never `null`. It was also emitted when a member muted: use
  `voiceStateUpdate` for that (#833).
- A move emits `voiceLeave`, `voiceJoin`, `voiceMove`, then `voiceStateUpdate`.
  `voiceLeave` used to come last (#833).
- `ActionMetadata.channelId` and `duration` are optional and can be `null`, because
  an action needs one or the other (#835).
- The deprecated members are removed (#863). Remove the `force` argument of the
  `fetch` of the channel, emoji, member, member role, role, sticker and auto
  moderation rule managers, it had no effect. Write `validateEnvironmentOf`
  instead of `validateEnvironment`, `ReactionManager` instead of `ReactionManger`,
  `InteractionContextType.botDm` instead of `botPrivate`, and `resolveCategory()`
  instead of `category` on the channels. `MessageEmbedBuilder` is gone, use
  `MessageBuilder`. `member.timeout` and `MemberTimeout` are gone, use
  `member.isExcluded` and `member.excludedUntil`. `MemberBuilder.exclude()` and the
  `isExcluded` parameter are gone, pass `exclude: Exclusion.set(duration: ...)`.
  `member.flags.guild` is gone, use `member.resolveGuild()`.
- `member.setUsername`, `enableMfa`, `disableMfa` and `toggleMfa` are gone, because
  Discord does not accept them for a guild member: use `setNickname` for the name
  shown in a guild, and there is no replacement for the others (#864).
- `User.createdAt` is a `DateTime`, never `null`: it is read from the id of the
  user (#864).
- `PublicThreadChannel` and `PrivateThreadChannel` share the getters of
  `ThreadChannel`, now an abstract class, with the same types: `ownerId` is a
  `Snowflake?`, `lastPinTimestamp` a `DateTime?`, the counters and `flags` are
  `0` when Discord sends none, and `position` is `0`. `resolveOwner()` returns a
  `User?`, `null` without an owner, and the constructor of
  `PrivateThreadChannel` takes `(properties, metadata)` (#865).
- A thread no longer has `bitrate`, `userLimit`, `rtcRegion`, `channelId`,
  `setDescription`, `setCategory`, `setNsfw`, `setDefaultAutoArchiveDuration`
  nor `setDefaultThreadRateLimitPerUser`, which Discord ignores for a thread:
  write `parentId` instead of `channelId`, and `setAutoArchiveDuration` instead
  of `setDefaultAutoArchiveDuration` (#865).
- `PrivateButtonContext.authorId` and `resolveAuthor` are gone: use `ctx.userId`
  and `ctx.user` (#866).
- `PrivateSelectContext.resolveUser` and `SelectContext.memberId` and
  `resolveMember` are gone: use `ctx.user`, `ctx.member` and `ctx.userId` (#866).
- Every button, select and modal context has `userId`, `guildId`, `channelId`,
  `resolveGuild()` and `resolveChannel()`, and a guild context has `member` where
  a private context has `user`. The interfaces give both as nullable (#866).
- `resolveMessage()` of a button works in a direct message and returns `null`
  when the message is missing, as a select does (#866).
- `GuildSelectContext` takes a `member` in place of `guildId` and `memberId`,
  `PrivateSelectContext` takes a `user` in place of `userId`, and
  `PrivateButtonContext` takes a `user` in place of `authorId` (#866).
- `GuildSelectContext.fromMap` and `PrivateSelectContext.fromMap` take a
  `MarshallerContract` first, and `resolveChannel` of a button no longer throws
  for a missing channel (#866).
- The guild is the first argument of every event that gives one (#867):
  `guildMemberAdd`, `guildMemberRemove`, `guildBanAdd`, `guildBanRemove`,
  `guildEmojisUpdate`, `guildThreadDelete`, `guildThreadListSync` and the three
  `guildThreadMember` events. `handle(Member member, Guild guild)` becomes
  `handle(Guild guild, Member member)`, and the same for the `client.events.guild`
  methods.
- `guildThreadMemberUpdate`, `Add` and `Remove` give `guild`, `thread`, then
  `member`, and `guildThreadCreate` names its second argument `thread`, not
  `channel` (#867).
- `GuildRolesCreateEvent`, `GuildRolesUpdateEvent` and `GuildRolesDeleteEvent`
  become `GuildRoleCreateEvent`, `GuildRoleUpdateEvent` and `GuildRoleDeleteEvent`
  (#867).
- `client.events.guild.selectChannel`, `selectRole`, `selectMember` and
  `selectText` become `channelSelect`, `roleSelect`, `memberSelect` and
  `textSelect`, and `client.events.private.selectUser` and `selectText` become
  `userSelect` and `textSelect` (#867).
- The mentionables of `guildMentionableSelect` are a `List<Object>`, and those of
  `privateMentionableSelect` a `List<User>`, in place of a `List<dynamic>` (#867).
- Every edit that Discord answers with the entity returns the updated one, and the
  object in hand is not modified (#868): `final renamed = await guild.setName('x')`
  gives the renamed `Guild`, and the same for a role, an emoji, a member, a
  message, a channel and a thread. A setter gives the type of its channel, and
  `channel.update` a `GuildChannel`, because it can change the type. The methods
  that Discord answers with a 204 stay `Future<void>`.
- Two objects of the same entity are equal when they have the same type and the same
  id, whatever their other fields (#869): a `Member` is compared by its id and its
  guild, an `Invite` and a `GuildTemplate` by their code. The `before` and `after`
  of an update event are now equal, and `after.hasSameValues(before)` tells whether
  a value changed (#880).
- `package:mineral/mineral.dart` exports the API, the container, the events, the
  utilities and the contracts, and no longer every implementation: import
  `package:mineral/services.dart` for the HTTP client, the encoders or the
  marshaller. `Placeholder`, `EnvPlaceholder`, `FileStorage` and `MemoryStorage`
  stay, and `InteractionContract`, `LogLevel` or `InteractiveButton` are new (#870).
- `package:mineral/contracts.dart` exports the contracts only. The classes
  `CommandInteractionManager` and `InteractiveComponentManager` are in
  `package:mineral/services.dart` (#870).

## Added

- `ClientBuilder.receiveInteractionsOverHttp` for a bot that only has commands
  and components: the gateway is not contacted (#767).
- `ClientBuilder.setShards` to run the shards in several processes (#768).
- `waitForMessage`, `waitForButton` and `waitForSelect` in the command and
  component contexts (#766).
- `client.events.guild.mentionableSelect` and `client.events.private.mentionableSelect`
  (#867).
- `addCollapsible` and `addOverflowMenu` on `MessageBuilder`, `addColorPicker` on
  `ModalBuilder`, and a `size` for `Thumbnail` (#765).
- `client.health` gives the state and the latency of each shard (#764), and
  `isCacheAvailable` (#777).
- `client.run` stops the bot on `SIGINT` and `SIGTERM` (#759), also while it
  starts (#790). It sets the exit code to 1 after a fatal gateway error (#778).
- `CommandFailure.interaction` answers the member when a command throws, and an
  autocomplete that throws reaches `onCommandError` (#758).
- `client.onComponentFailure` does the same for the components (#780).
- `timeout` and `maxBytes` on `AttachedFile.fromNetwork` and `fromMediaItem`, 30
  seconds and 25 MiB by default. An answer that is not 2xx throws (#787).
- The audit log actions and the thread, voice and moderation types that the
  entities give are exported (#791).
- `hasSameValues` on the entities compares all their values, not only their id:
  `if (after.hasSameValues(before)) return;` skips an update that changed nothing.
  The objects without an id, such as `Color`, `Permissions`, `MessageEmbed` or
  `ChannelPermissionOverwrite`, are equal when their values are (#880).

## Fixed

- A 429 on a request that returns a list is waited for and sent again. It used
  to throw a `TypeError` (#771).
- The events are still emitted while the cache is down. Once it is back, it is
  cleared before its first use (#777).
- `bot.setPresence` sends a status that Discord knows (#773).
- `member.resolvePresence` sends a nonce that Discord gives back (#774).
- A connection that opens without an answer is dropped after 30 seconds (#778).
- At most 120 messages per minute leave on a gateway connection, heartbeats
  first. A queued message no longer throws with the ETF encoding (#790).
- A select in a modal is read by its type, not by its custom id (#780).
- An error thrown by `onComponentError` or `onEventError` is logged (#780).
- A value that Discord adds to an enum no longer loses the event (#781).
- With `setShards`, a task that failed no longer runs twice. Two stores given by
  `client.guildStore` for one name no longer lose an update (#782).
- The time limit of a request covers its whole answer, and an emoji cannot change
  the route of a reaction (#788).
- A slash command and a context menu command can have the same name (#751), and
  two sub-commands an option of the same name (#752).
- Answers that come back out of order no longer cause a 429 (#753).
- A channel select reads only the picked channels (#756).
- Webhook tokens are no longer written in the cache (#757).
- A member can clear a user, role, channel or mentionable menu: the handler gets an
  empty list. The interaction used to fail (#831).
- The audit logs of a bulk delete and of a member prune reach `guildAuditLog`. They
  were lost, because Discord sends their numbers as texts (#834).
- `rulesManager.create` accepts an action with a metadata: an alert channel, a
  timeout or a message. It used to throw before the request (#835).
- `guildRuleExecution` and the moderation rules give the metadata of their actions.
  It was always `null`. An execution outside a channel also reaches the handler
  (#836).

## Performance

- `member.roles.highest` and `isAbove` read the cached roles (#785).
- Without a cache, a guild of 1,000 members is read in 8 µs at startup instead of
  2.2 ms (#786).
- A bulk delete sends two commands to the cache, whatever the number of messages
  (#784).

# 5.4.0

Minor release on top of 5.3.0. Scheduled tasks and guild settings survive
restarts, guards, pagination and confirmation are built in, requests are spread
over Discord's limits and errors that used to stay silent reach your code. Some
checks can stop a bot that started on 5.3.0: read "Before you upgrade".

## Before you upgrade

- A command that Discord would refuse now throws when you register it: a
  duplicate, a missing description or handler, a name with an apostrophe, an
  option that is not in lowercase. Discord refused the whole list of commands
  in these cases (#700, #706).
- An id that is not made of digits throws an `ArgumentError` before the request.
  Tests that use ids such as `'general'` must switch to digits (#702).
- `guild` updates and deletions that Discord refuses throw an
  `HttpStatusException`. They used to fail without an error (#684).
- `guildCreate` is emitted before the commands of the guild are registered
  (#712).
- Classes that implement an interface of the framework, test fakes for instance,
  must add its new members. Bots that only use them are not affected:
  `InteractionContract.wait` takes `ephemeral` (#698); `ButtonContext`,
  `SelectContext`, `ModalContext`, `BaseMessage` and `GuildMessage` have more
  members (#704); `ShardAuthenticationContract` has `shutdown` (#689);
  `WebsocketOrchestratorContract` has `onFatalError` (#701);
  `DataStoreContract` has `ban` and `MessagePartContract` has `bulkDelete`
  (#714); `InteractionContract`, `InteractionPartContract` and
  `ComponentContext` have more members (#720).
- `CacheKey.voiceState`, `CacheKey.voiceStateIndex` and the `voice_states/` rule
  of `CacheTtlPolicy` are removed: voice states are no longer written in the
  cache (#719).

## Added

- `ClientBuilder.setStorage` with `FileStorage` or your own `StorageContract`,
  used by `client.scheduler` and `client.guildStore`. Without it both stay in
  memory. `every` and `daily` jobs are not persisted (#718).
- Guards decide before a command or a component handler runs: `addGuard` on the
  command builders, `Guarded` on components, with `Cooldown`,
  `RequirePermissions` and `RequirePremium`. `Cooldown` starts again with the bot
  (#723).
- `Paginator` for lists longer than one message, and `interaction.confirm` to ask
  a yes or no question (#724).
- `interaction.update` replaces a component message in one request. Every context
  has `locale`, `guildLocale`, `entitlements` and `hasEntitlement`, and
  `Lang.esLA` is added (#720).
- `guild.bans` and `channel.messages.bulkDelete`. `message.delete` takes a
  `reason` (#714).
- `member.isAbove`, `role.isAbove` and `member.roles.highest()` compare the role
  hierarchy (#716).
- `setPermissionOverwrite` and `removePermissionOverwrite` on channels,
  `addMember` and `removeMember` on threads, `channel.messages.history()` and
  `transcript()`, and `message.authorName` (#721).
- `HttpStatusException.code` gives the error code of Discord (#722).
- At startup the bot warns about each handler whose intent is missing (#715).
- `setDefaultPermissions([Permission.banMembers])` on slash, user and message
  commands: only the members who have these permissions see the command. An empty
  list keeps it for administrators (#709).
- `CustomIdPattern('ticket:close:{ticketId}')` as the `customId` of an event or
  of an interactive component. `build` makes the id of each button, `parse`
  reads the value back (#710).
- `client.onComponentError`, `client.onEventError` and `client.onFatalError`
  (#701).
- `interaction.wait(ephemeral: false)` defers a public reply. The default stays
  ephemeral (#698).
- `ClientBuilder.setAllowedMentions` sets who the bot pings by default (#703).
- `member`, `guildId`, `channelId` and `messageId` on the component contexts,
  `pin`, `unpin`, `delete` and `updateAttachments` on `BaseMessage`, `crosspost`
  and `createThread` on `GuildMessage`, without a cast (#704).

## Fixed

- Muting a microphone no longer emits `voiceConnect` again, and
  `voiceDisconnect` is no longer missed (#719).
- `member.ban` no longer sends `delete_message_seconds: null` (#714).
- The bot sends at most 50 requests per second, the global limit of Discord. A
  bot in several hundred guilds no longer starts with guilds that have no
  commands (#711).
- A rate limit reached on one channel, guild or interaction no longer delays the
  others (#682).
- With a cache, the packets of one guild are handled in the order Discord sent
  them, so `before` and the cache stay right (#712).
- An error raised while a command reads its options reaches `onCommandError`. It
  used to leave the command without an answer (#683).
- `guildDelete` is no longer emitted during a Discord outage (#687).
- A message with a file is sent again after a rate limit instead of being lost
  (#688).
- `client.dispose()` closes the cache and stops the pending reconnections (#689).
- `Typing.timestamp` gives the right date (#686).
- `TOKEN` is the only required variable. The API versions default to 10 and the
  log level to `INFO`. The `discordRestHttpVersion` and `discordWssVersion`
  parameters of `AppEnv` no longer have an effect (#685).
- `Event.parameters`, read by `mineral_cli`, matches the handlers (#708).

## Performance

- `MemberRecord.humans` and `bots` read the members once (#705).

# 5.3.0

Minor release on top of 5.2.0. A shard now resumes its session after a
disconnection, packets that nobody listens to no longer cost anything, and
interactions are built from their payload. It also repairs public methods that
failed on every call and makes the API consistent. That last part breaks some
code that worked on 5.2.0: read "Breaking changes" before you upgrade.

## Breaking changes

These changes need an edit in your code. The compiler reports them, except the
`null` returned by `get` and a `guildMemberUpdate` closure without parameter
types: check these two by hand.

- `reason` is always a named parameter. It was positional in
  `member.setNickname`, `member.setUsername`, `role.setName`, `role.setColor`,
  `role.setHoist`, `role.setUnicodeEmoji` and `role.setMentionable`:
  `member.setNickname('name', 'reason')` becomes
  `member.setNickname('name', reason: 'reason')`.
- `guildMemberUpdate` receives `(guild, before, after)` like every other update
  event, instead of `(guild, after, before)`. `before` is `null` when the member
  was not cached: Discord only sends the new state, and `before` used to be a
  copy of `after`.
- The `get` method of the managers returns `null` when Discord answers 404,
  instead of throwing. This covers members, roles, emojis, stickers, rules,
  channels, scheduled events, messages and application emojis. Other errors
  still throw. Replace a `catch` used to detect an unknown item with a `null`
  check.
- `CommandBuilder` in `package:mineral/api.dart` is now the interface shared by
  the command builders. The class that had this name could not be registered.
- A custom `MessagePartContract` takes an optional `guildId` in the methods that
  return messages. A custom `InteractionPartContract.createFollowup` returns the
  id of the created message (#651).
- The constructors of `GuildButtonContext`, `MessageCommandContext` and
  `UserCommandContext`, called by the framework, require the member or the user
  who triggered the interaction (#648, #649).

## Added

- `ctx.channelPermissions` gives the permissions of the bot and of the invoking
  user in each channel picked in a slash command option, a channel select or a
  modal: `ctx.channelPermissions[channel.id]?.bot?.has(Permission.sendMessages)`.
  Discord sends them with the interaction, so no request is made (#608).
- `message.components` returns typed components (`Container`, `TextDisplay`,
  `Button`...), and `message.rawComponents` the maps sent by Discord.
  `MessageBuilder.fromComponents(message.components)` rebuilds a message to edit
  it (#659).
- `MessageBuilder.allowedMentions` chooses who a message pings.
  `AllowedMentions.none()` pings nobody (#652).
- `setArchived` and `setLocked` on threads and on `ThreadChannelBuilder` (#658).
- `member.createDm()` and `member.resolveUser()` (#660).
- `member` on `GuildButtonContext`, the member who clicked (#648).
- `user` and `member` on `MessageCommandContext` and `UserCommandContext`, the
  person who ran the command (#649).
- `interactionId`, `userId`, `member`, `user` and `guild` on
  `AutocompleteContext` (#650).
- `MessageChannel`, the common type of the channels that have `messages` and
  `send`: text, announcement, voice and stage channels, threads and direct
  messages. `message.resolveChannel<MessageChannel>()` works for all of them.
- `send` on voice and stage channels. `send` on a thread returns the message.
- `MessageManager`, `ReactionManager` and `RulesManager` are exported.
- `guildId` on the button contexts, `null` in a direct message.
- A failed request throws an `HttpStatusException` with its `statusCode`. It is
  still an `HttpException`.

## Deprecated

- `ReactionManger`, renamed `ReactionManager`.
- `InteractionContextType.botPrivate`, renamed `botDm`. The two enums with this
  name are now one, and importing `api.dart` with `contracts.dart` no longer
  conflicts.

## Performance

- A gateway packet is no longer turned into an event when no handler listens to
  it. Without a handler, 72 packet types (presence updates, member and role
  updates, message deletions, poll votes and others) no longer send REST
  requests or build entities. Handlers added or removed at runtime count from
  the next packet.
- The cache is kept up to date by dedicated listeners that read only the gateway
  payload and the cache. They run without a handler when a cache is configured.
- Commands, autocomplete, buttons, modals and select menus build their members,
  users and roles from the interaction payload. Without a cache, a slash command
  sends 2 requests at once instead of 3 to 4 in a row, and a button or a modal
  sends none. With a filled cache, `ctx.guild` no longer costs a request.

## Gateway

- A shard resumes its session when Discord asks it to reconnect, when the
  network drops, and when a heartbeat is not acknowledged. Discord then replays
  the missed events. It used to open a new session, which lost them, sent every
  `GUILD_CREATE` again and used one of the 1000 daily `IDENTIFY`.
- A new session is only opened when Discord ends the previous one: invalid
  session, or close codes 1000, 4005, 4007 and 4009. It uses the main gateway
  url again instead of the resume url.
- A dead connection is detected after one missed heartbeat acknowledgement
  instead of three.
- `ready` is emitted even when registering the global commands fails. The error
  is logged, and the next `READY` tries again.

## Changed

- A packet without a handler no longer fills the cache through REST lookups, and
  a malformed payload on a skipped packet is no longer logged.
- The cache is updated even when the REST lookup needed by the event fails.
- The member of an interaction has the roles and permissions sent by Discord,
  even when the cache holds an older version. `permissions` was always empty.
- `ctx.guild` of a slash command comes from the cache when it is there.
- Members and users read from an interaction are not written to the cache. Their
  `assets.banner` can be `null`, since Discord may leave it out.
- `AutocompleteContext.fromMap` and `GuildModalContext.fromMap`, called by the
  framework, take the marshaller as first argument.

## Fixed

- A bot that called `validateEnvironmentOf` and got its configuration from the
  process environment, as in Docker, failed to start. `env_guard` 1.3.4 is now
  required.
- A followup sent its content in the wrong shape, and editing or deleting it
  targeted the wrong message. Both apply to the last followup, and throw a
  `StateError` when there is none (#651).
- Command names accept accented letters, such as `échanger`. Localized names are
  sent in lowercase (#653).
- The names of sub-commands and groups are checked and sent in lowercase, like
  the names of commands (#654).
- `member.edit` only sends the values set on the builder. It sent `nick: null`
  on every call.
- `member.edit` can exclude a member or end the exclusion:
  `MemberBuilder(exclude: Exclusion.set(duration: ...))` and
  `MemberBuilder(exclude: Exclusion.remove)`. `MemberBuilder.isExcluded` and
  `MemberBuilder.exclude()` never had an effect and are deprecated.
- `member.isExcluded` and `member.excludedUntil` tell whether a member is
  excluded. They replace `member.timeout`, now deprecated, which still reported
  an exclusion after its end.
- `member.exclude()` without a duration excludes for 28 days. It had no effect.
- The message of a failed request names the method once: `PATCH /guilds/...`
  instead of `PATCH PATCH /guilds/...`.
- `member.flags.allowBypassVerification`, `disallowBypassVerification` and
  `sync` threw on every call. The first two now keep the other flags.
- `channel.messages.getOrFail` threw on every call.
- `reaction.resolveChannel` looked for a channel with the id of the message.
- Reading an emoji from the cache threw.
- `guildId` threw on the message returned by `send`, `sendPoll`, `reply`,
  `forward`, `updateAttachments`, `messages.get`, `messages.fetch`,
  `messages.fetchPins` and the message search, and after a `message.edit` with a
  cache. `forward` reads the target channel from the cache, or with one more
  request when it is missing.
- `resolveMessage` on a pin or unpin audit log used the guild id as the channel
  id, and the id of the author as the id of the message.
- Files placed in a container or used as a section thumbnail are uploaded.
- `EntitlementType` has the eight documented types. Entitlements other than an
  application subscription, such as a one-time purchase, threw.
- With a cache, `guildThreadUpdate` and `guildThreadDelete` were never emitted
  for a thread missing from the cache. They now carry `null` as the previous
  thread.
- With a cache, a deleted thread stayed in the cache, and `guildThreadUpdate`
  and `guildThreadDelete` never received the cached thread. Threads are stored
  under `channels/<id>` but were looked up under `threads/<id>`.
- With a cache, `guildChannelUpdate` always received `null` as the previous
  channel.
- A deleted scheduled event was written back to the cache instead of removed.
- `guildThreadMemberRemove` was never emitted, and `guildThreadMemberAdd`
  logged an error when the packet had no removed member. A member that Discord
  does not return is skipped with a warning.

# 5.2.0

Minor release on top of 5.1.0. It brings the framework back in line with the
Discord API changelog (June 2025 to December 2026): message attachments,
the new modal components, gradient role colors, voice channel status, guild
message search, invite targets and computed permissions. It also fixes a
large batch of defects found by the 2026-10 audit (chantier #491) and by
serializer round-trip tests: broken thread, pin, member and interaction
routes, gateway events that never fired, DM handling, reconnection and
rate-limit edge cases. The gateway and voice hot paths are cheaper. Nothing
here is breaking for code that worked on 5.1.0; the only removals are
internals that had no callers (see "Removed").

## Added — Discord API parity (changelog 2025-06 to 2026-12)

- `Message.attachments`, with `Attachment` and `AttachmentFlag` (spoiler and
  content-scan flags); `Message.updateAttachments` edits the description or
  spoiler state of a kept attachment (#601, #604).
- `Option.attachment(fileTypes:)` filters the files a user may pick (#602).
- `Message.actorId`, and the `audio` and `components` embed types (#603).
- Modal components `RadioGroup`, `CheckboxGroup`, `Checkbox` and `FileUpload`,
  through `ModalBuilder.addRadioGroup`, `addCheckboxGroup`, `addCheckbox` and
  `addFileUpload`; `addSelectMenu(isRequired:)` makes a select optional
  (#311, #599, #600).
- `MessageManager.fetchPins` lists the pins of a channel page by page (#597).
- `Guild.searchMessages` searches the messages of a guild (#605).
- Invites accept `roleIds` and `targetUserIds`; `Invite` manages its target
  users (#613).
- `Role.colors` and `RoleColors` for gradient and holographic roles, on read,
  create and update (#609).
- `RoleManager.fetchMemberCounts` (#610).
- `User.primaryGuild`, the guild tag of a user (#611).
- `MemberManager.updateCurrent` sets the bot's own nickname, avatar, banner
  and bio in a guild (#612).
- `Member.fetchPermissions`, `Member.fetchPermissionsIn`,
  `Role.fetchPermissions` and `Role.fetchPermissionsIn` return the permissions
  Discord computes (#607).
- Voice channel status: `GuildVoiceChannel.setStatus`,
  `Permission.setVoiceChannelStatus`, the `voiceChannelStatusUpdate`,
  `voiceChannelStartTimeUpdate` and `guildChannelInfo` events, and
  `Guild.requestChannelInfo` (#606).
- `ChannelFlag`, `ChannelProperties.channelFlags` and
  `GuildChannel.isObfuscated` (#598).
- Audit log types `channelPositionUpdate`, `rolePositionUpdate`,
  `voiceChannelStatusCreate` and `voiceChannelStatusDelete` (#614).
- `ImageExtension.avif` and `ImageAsset.makeUrl(animated:)` (#615).
- `Activity.stateUrl`, `detailsUrl`, `statusDisplayType` and `assets` (#617).

## Added — other

- `User.createDm` and `PrivateChannel.send` (#583).
- Role permissions can be updated (#584).
- Discord permission bits 41 to 52 (#586).
- `mineral_test` simulators run the bot's real handlers (#591).
- `resolveCategory` on channels (#576).

## Fixed — Discord API parity

- `SubscriptionStatus.inactive` and `ending` were swapped; Discord returns
  `INACTIVE = 1` and `ENDING = 2` (#596).
- A query string written in an endpoint was dropped by the HTTP client, so
  `messages.fetch(limit:, before:, after:, around:)` returned the default
  page (#618).
- Pin and unpin call `/channels/{id}/messages/pins/{id}`; the previous routes
  are deprecated (#597).
- A channel the bot cannot view arrives named `___hidden___`; it is now
  detectable, and guild channels keep `flags` through the cache (#598).
- An `ATTACHMENT` command option handed the handler a bare id; it now hands
  the resolved `Attachment` (#602).
- A select submitted without values in a modal reached the handler as `''`;
  it is now an empty list (#600).
- An audit log entry with no typed action lost its type and was dispatched as
  `AuditLogType.unknown` (#614).
- `ImageAsset.makeUrl` never built a valid CDN url (#615).
- The application flags are read from `flags_new` when Discord sends it
  (#616).
- `Activity.emoji` was built from the activity's own name and id (#617).

## Fixed — REST routes and managers

- Threads: listing reads the `threads` key, archived threads use the
  `threads/archived` routes, creation sends `auto_archive_duration`, and
  private and announcement threads serialize (#577, #578, #579, #580).
- Polls are created with their duration in hours (#581).
- `members.fetch` paginates with `limit=1000` (#573); `members.edit` sends
  the builder nickname (#574); the ban reason is forwarded (#575).
- `messages.fetch` forwards its filters to the datastore (#572).
- A category channel no longer throws (#576).
- Guild select menus resolve their message by channel id (#570); mentionable
  select menus have typed defaults (#568).
- The thread, audit log, poll vote and moderation types are exported from
  `api.dart` (#582).
- `wait` and `noReply` are sent to the interaction callback route (#569);
  buttons nested in containers and sections are routed, and string-only modal
  data reaches the handler as `Map<String, String>` (#567, #566).
- `RedisProvider` scopes its keys and `clear()` to a key prefix, and
  `REDIS_PASSWORD` is optional in `fromEnvironment` (#589, #588).

## Fixed

- A thrown HTTP transport error (timeout, socket error past the retry cap)
  left an orphaned `Completer` in `RequestBucket` and terminated the process;
  the error now reaches the caller once (#492).
- Global slash commands used inside a guild received a `GlobalCommandContext`
  because the dispatcher read `data.guild_id` (the registration guild) instead
  of the interaction `guild_id` (#493).
- Slash commands invoked in a DM threw a `TypeError`: `GlobalCommandContext`
  now reads the invoking `user`, with `member.user` as fallback (#501).
- `Shard.onceEventQueue` retained every READY/GUILD_CREATE payload for the
  life of the process; removed (#494).
- `MemberSerializer` dropped `nickname`, `timeout` and `premiumType` after a
  cache round trip; `GUILD_MEMBERS_CHUNK` completed the `members` target with
  a presence and hung the caller on an empty chunk (#495).
- A second reconnect could start during the backoff of the first, opening two
  sockets on one shard; `send()` on a closed socket no longer re-fires
  `onClose` (#496).
- `ResilientHttpClient` retried POST/PATCH on 5xx, duplicating requests
  Discord had already processed; only GET/PUT/DELETE are retried (#497).
- `FakeCacheProvider` returned a single value from `whereKeyStartsWith` and
  ignored TTLs; it now mirrors `MemoryProvider` (#498).
- Webhook/interaction tokens no longer appear in decode-error messages; only
  401 from `/gateway/bot` maps to `TokenException`; channel and mentionable
  select menus work in DMs (#499).
- A modal submitted in a DM never reached `PrivateModalSubmitEvent`: the
  packet ignored the bot-DM interaction context, and `PrivateModalContext`
  read the raw `user` object as an already normalized one.
- `guild.assets.setIcon`, `setBanner`, `setSplash` and `setDiscoverySplash`
  sent a made-up CDN URL instead of the image. They now send the file as a
  base64 data URI, as Discord requires.
- Require `env_guard` `^1.3.3`. With 1.3.2 a variable set in both the process
  environment and the `.env` file made startup throw, and a value containing
  `=` or `:` failed to parse. Process values now win over the file (#549).
- A 429 `retry_after` that is not a finite number falls back to 1 s, and the
  wait is capped at 10 minutes instead of sleeping for whatever the body says.
- A new gateway session no longer identifies with the previous sequence
  number, and `resume()` without a session id reconnects instead of sending a
  `RESUME` with a null `session_id`.
- A non-fatal error during a reconnect, resume or heartbeat was rethrown into
  an unawaited future and could terminate the process. It is logged and a new
  attempt is scheduled; the attempt cap still ends in the fatal path.
- `GUILD_CREATE` is dispatched even when the guild command registration
  fails; the failure is logged.
- `MediaGallery` and `Section` throw `ArgumentError` on an invalid
  composition. The checks were `assert`s, stripped from compiled bots.
- `RouteKey.toString()` no longer contains the webhook or interaction token.
- `Role.icon` and `Role.unicodeEmoji` were always null: `normalize` dropped
  both fields (#481).

## Performance (chantier #503)

- The gateway trace payload is redacted lazily: 25 ms per 775 KB
  `GUILD_CREATE` (vs 3 ms to parse) no longer burned on every frame when
  `LOG_LEVEL` is above trace (#504).
- `registerServer` skips the guild-command `PUT` when there is no guild
  command or the payload is unchanged since the last successful `PUT` (#506).
- One `VoiceStateUpdatePacket` replaces the five voice listeners: one cache
  read and at most one write per event; a channel move no longer wipes the
  cached state (#508).
- Voice channels read their members from a per-guild voice-state index
  instead of scanning the whole keyspace; the old prefix also matched other
  guilds (#505, #509).
- `ResponseImpl.uri` is redacted; transport errors are rethrown as
  `HttpException` with a redacted route; the reconnect guard times out a
  hanging `disconnect()`; typed packet listener calls; throttled rate-limit
  eviction; `int` shard math (#510).

## Fixed — gateway events that never fired

- `THREAD_LIST_SYNC` and `THREAD_MEMBER_UPDATE` had a packet class but were
  never subscribed, so `GuildThreadListSyncEvent` and
  `GuildThreadMemberUpdateEvent` never fired. Both are subscribed, read the
  payload Discord sends, and `events.guild.threadListSync` is added (#208).

## Removed

- `RequestExecutor`, `HttpEndpoint` and `RateLimitRegistry.delayFor` (no
  callers).

## Fixed — found by serializer round-trip tests (#483)

Every serializer now has a `normalize -> serialize` test fed with the payload
Discord sends. The tests surfaced these defects:

- `User.premiumType` was always `none`, and the avatar decoration URL was
  built from the SKU id instead of the asset hash.
- An embed without an `id` (every embed Discord sends) threw in `normalize`;
  `MessageEmbed.assets` was always null; a field without `inline` threw.
- `PollSerializer` read answers at the wrong depth, could not serialize its
  own `normalize` output, and threw on a poll without `message_id`.
- Thread metadata (`archived`, `locked`, duration, timestamp) was always the
  default for public, private and announcement threads.
- Text and voice channels dropped `nsfw`, `last_message_id`, slowmode,
  bitrate, user limit, region and video quality on the way to the cache.
- A DM channel without a name was named after the recipients' raw maps.

# 5.1.0

First release since 5.0.0. It carries the `Server` → `Guild` rename, the
WebSocket resilience work, and the audit remediation from chantier #458.

## Breaking changes — `Server` → `Guild` rename

All framework identifiers that used the word "server" to refer to a Discord
guild have been renamed to "guild" for consistency with the Discord API.

### Renamed classes and types

- `Server` → `Guild`
- `ServerMessage` → `GuildMessage`
- `ServerSettings` → `GuildSettings`
- `ServerAssets` → `GuildAssets`
- `ServerSubscription` → `GuildSubscription`
- `ServerChannel` → `GuildChannel`
- `ServerTextChannel` → `GuildTextChannel`
- `ServerVoiceChannel` → `GuildVoiceChannel`
- `ServerAnnouncementChannel` → `GuildAnnouncementChannel`
- `ServerCategoryChannel` → `GuildCategoryChannel`
- `ServerForumChannel` → `GuildForumChannel`
- `ServerStageChannel` → `GuildStageChannel`
- `ServerCommandContext` → `GuildCommandContext`
- `ServerButtonContext` → `GuildButtonContext`
- `ServerModalContext` → `GuildModalContext`
- `ServerSelectContext` → `GuildSelectContext`
- `ServerBucket` → `GuildBucket`
- `ServerEvents` → `GuildEvents`
- `ServerBanAddEvent` → `GuildBanAddEvent`

### Renamed fields and parameters

- `serverId` → `guildId` on all entities, managers, and datastore parts
- `resolveServer(...)` → `resolveGuild(...)` (marshaller API)
- `client.events.server` → `client.events.guild`

### Renamed event labels

- `serverCreate` → `guildCreate`
- `serverUpdate` → `guildUpdate`
- `serverDelete` → `guildDelete`
- All `Server*Event` metadata strings → `Guild*Event`

### Cache key changes

Cache keys changed from `server/...` to `guild/...`. **Deploy cache
invalidation is required** — any persisted cache entries under `server/...`
keys will not be read after upgrading.

### Migration

Search-and-replace `Server` → `Guild` (CamelCase) and `server` → `guild`
(snake_case / camelCase prefix) across your bot source code, excluding
HTTP-layer strings such as "internal server error".

## Breaking changes — public surface

Several of these sit on code paths that threw on every invocation, so no
consumer had working code to break — but all are public-surface changes and are
listed as such.

- **`VoiceState.isDiscoverable` removed.** `discoverable` is not part of
  Discord's voice state object; the field never carried data and `serialize`
  null-cast on every voice state, so no `VoiceState` could ever be obtained.
- **`Invite.inviterId` and `Invite.createdAt` are now nullable.** Vanity invites
  genuinely have no inviter, and `created_at` only appears on the Invite
  Metadata extension. A placeholder id would not have stayed inert:
  `Invite.resolveInviter()` turns it into a real `GET /users/{id}`.
- **`Permission.usePublicThreads` and `Permission.usePrivateThreads` removed.**
  They duplicated the bit values of `createPublicThreads`/`createPrivateThreads`,
  which made every permission bitfield round-trip carry into the adjacent bit.
  Discord itself renamed these; the `create*` members are the current names.
- **`CommandBuilder` now declares members.** It was an empty marker interface;
  it now requires `name`, `context`, `toJson()`, `reduceHandlers()` and
  `declaration`. Downstream code that implements it must supply them. This is
  what removes five duplicated type-switches from the command manager and makes
  a new builder type a compile-time concern rather than a runtime throw.
- **`CommandDefinitionBuilder.context<T>()` renamed to `configure<T>()`.** It
  collided with the interface's `context` getter. The renamed method had no
  usages anywhere in the repository and no tests; the `context` getter is the
  established convention across the other builders.
- **`CommandDeclarationBuilder.reduceHandlers(String)` is now no-arg.** Every
  call site passed the receiver's own `name`.
- **`EnvPlaceholder()` no longer exposes anything without an explicit
  allowlist.** It previously copied the entire process environment — bot token
  included — into a public substitution table. Pass
  `EnvPlaceholder(keys: {...})` to opt in; the bot token is excluded
  unconditionally regardless of the allowlist.

## Fixed — paths that were broken on every call

- `message.delete()`, `message.pin()` and every reaction threw a raw `TypeError`
  (204 responses were cast through an untyped empty-map literal).
- `guild.roles.get/create/update` and `guild.emojis.fetch/get` threw
  `type 'Null' is not a subtype of type 'String'` — five datastore parts omitted
  the `guild_id` injection their siblings perform.
- `Guild.assets.icon`, `.splash`, `.banner`, `.discoverySplash`,
  `settings.bitfieldPermission`, `.afkTimeout`, `.hasWidgetEnabled`,
  `.vanityUrlCode` and `.maxVideoChannelUsers` were silently always null or
  false — `serialize` read flat keys that `normalize` nests.
- Every voice-state deserialization threw; every GIF and LOTTIE sticker threw
  `StateError` (`FormatType` declared only two of Discord's four values).
- Emoji `roles` were read as objects; Discord sends bare snowflake strings, and
  the ids were mapped to the wrong cache-key namespace.
- Button clicks in direct messages dispatched nothing at all — not the
  component handler, not even `Event.privateButtonClick`. The private handler
  matched `ButtonType` against the button's `custom_id` instead of its `type`,
  so the lookup failed for every realistic id and the method returned early.
  Behind that sat two further defects: the interactive component manager was
  never called, and the author was read from `payload['member']`, which Discord
  omits in a DM. All three are fixed together; fixing only the first would have
  turned a silent no-op into a null-cast crash.

## Fixed — resilience

- A reconnect that failed before HELLO left `intentionalDisconnect` set forever,
  killing the shard permanently while the process stayed alive and looked
  healthy. The flag is now cleared in a `finally`, and a separate `shuttingDown`
  flag carries the dispose intent it was overloaded with.
- Resume connected to the bare `resume_gateway_url`, dropping `?v=` and
  `encoding=`. Under `encoding=etf` this made Discord fall back to JSON frames
  the ETF decoder silently discarded — permanent deafness. The URL is now built
  in one place, shared by the initial connect and the resume path.
- Gateway opcode handlers dropped the futures from `reconnect()`, `resume()` and
  `heartbeat()`, so a `FatalGatewayException` reached the root zone and
  terminated the host process.
- A malformed or deeply nested ETF frame raised `RangeError` or
  `StackOverflowError` — both `Error`, which the `on Exception` guard could not
  catch — killing the isolate.
- A consumer's button, modal or select-menu handler that threw killed the bot
  process. Component dispatch now awaits inside the same crash boundary
  `EventListener` already used, with an `onComponentError` callback.
- `ReadyPacket`'s guard spanned two awaits, so a second shard's READY issued a
  duplicate global-command registration; the staggered cache clear could also
  land after GUILD_CREATE had already hydrated the cache.

## Fixed — WebSocket resilience

- **H1** — WebSocket error handler is now always attached before the stream is
  listened to, preventing unhandled-stream-error crashes on connection failure.
- **H2** — Malformed or unexpected frame payloads are logged and dropped
  instead of crashing the shard message loop.
- **H3** — A `connect()` failure (e.g. `WebSocketException`, `SocketException`)
  now triggers the exponential-backoff reconnect strategy rather than silently
  hanging.
- **H4** — `resume()` and `reconnect()` are no longer fire-and-forget. A
  `FatalGatewayException` thrown when `maxReconnectAttempts` is exceeded is now
  caught by a supervised `catchError` handler and routed to a private
  `_handleFatal` helper (cancel heartbeat → disconnect client → invoke
  `onFatalDisconnect`). The `DisconnectAction.fatal` path likewise calls
  `_handleFatal` instead of throwing synchronously from a stream callback.
  Heartbeat Timer callbacks in `ShardAuthentication` are supervised by the same
  pattern via `_onHeartbeatError`. `onFatalDisconnect` is promoted to the
  `WebsocketOrchestratorContract` interface so any implementation (including
  test doubles) can register the callback.

## Fixed — correctness

- Unclassified HTTP statuses (304, 409, 413, 501) fell through the retry loop
  and re-sent the request up to five times — five messages, for a POST — then
  reported the failure as a rate limit. Statuses are now classified by range.
- Non-JSON error bodies (Cloudflare HTML pages) raised a bare `FormatException`
  that bypassed the retry path entirely and leaked the request queue entry.
- Slash-command registration ignored every HTTP failure except 400 and bypassed
  the rate-limit bucket entirely, so a bot in N guilds fired N unthrottled PUTs
  at startup and silently ignored the resulting 429s.
- Outbound timestamps were serialized in local time with no UTC offset, so
  `member.exclude()` could transmit an instant in the past and silently never
  apply.
- Invites were cached under the voice-state key, clobbering the inviter's cached
  voice state on the gateway path.

## Security

- The publish workflow no longer executes third-party dependency code in the job
  holding the pub.dev OIDC token. `verify` (`contents: read`) runs
  analyze/test/dry-run; `publish` (`needs: verify`, `id-token: write`) only
  publishes. `pubspec.lock` is now committed and CI resolves with
  `--enforce-lockfile`.
- The rate-limit registry no longer keys an unbounded map by raw interaction and
  webhook tokens, and evicts buckets whose reset window is long past.
- `package:mineral/api.dart` no longer re-exports the whole of `env_guard`.
  Seventeen files' worth of generic names (`Schema`, `Rule`, `Property`,
  `Validator`, `Loader`, ...) are no longer part of mineral's public namespace.

## Internal

- `ClientBuilder.build()`'s wiring is extracted into a pure `composeApp`
  function so the composition root can be tested. `build()` stays synchronous
  and its behaviour is unchanged. Both hand-closed construction cycles and
  `packetListener.init()` now have tests; deleting either line fails exactly one
  of them. `composeApp` and `AppComposition` are hidden from the public barrel —
  they exist for testability and expose internal types.

## Testing

The fixtures backing the marshaller tests were rebuilt from the Discord wire
format. They had been written to match what each serializer expected, so the
suite validated the code against itself — green while the framework was broken.
A `normalize -> serialize` round-trip assertion now guards that contract.

---

# 5.0.0

## Highlights

Mineral drops its built-in HMR scaffolding and relies on `package:hmr` ^2.0.0
running externally. The two-isolate model (main + development) is gone — bots
now execute in a single process and hot reload preserves both the Discord
gateway connection and in-memory state across edits.

## Breaking changes

- `ClientBuilder.setHmrDevPort(SendPort?)` removed. Bots no longer receive a
  `SendPort` from a parent isolate.
- `ClientBuilder.watch(List<Glob>)` removed. Configure watched paths in your
  app's `pubspec.yaml` under the `hmr.include` key instead.
- `main()` signature change. User entrypoints become standard
  `void main(List<String> args)` (no `SendPort? port` second argument).
- `HmrRunningStrategy` deleted. `Kernel` always uses `DefaultRunningStrategy`.
- `ReadyPacketMessage` and `RuntimeState.readyPacketMessage` removed — replay
  is no longer needed because the WebSocket session survives reloads in
  process.

## Migration

In your bot:

```diff
- import 'dart:isolate';
  import 'package:mineral/api.dart';

- void main(List<String> _, SendPort? port) async {
+ void main(List<String> args) async {
    final client = ClientBuilder()
-       .setHmrDevPort(port)
        .setIntent(Intent.allNonPrivileged)
        .build();
    await client.init();
  }
```

In your bot's `pubspec.yaml`:

```yaml
dev_dependencies:
  hmr: ^2.0.0

# optional, defaults to bin/<package>.dart
hmr:
  entrypoint: bin/main.dart
```

To run with hot reload:

```bash
dart run hmr
```

# 4.2.0

## What's Changed

- fix: late initialization error by @PandaGuerrier in https://github.com/mineral-dart/core/pull/101
- feat: Improve some changes by @LeadcodeDev in https://github.com/mineral-dart/core/pull/102
- feat: Upgrade of CLI service and some changes by @LeadcodeDev in https://github.com/mineral-dart/core/pull/103
- add soundboard feature by @PandaGuerrier in https://github.com/mineral-dart/core/pull/104
- fix: Lot of bug fixes (may refactoring) by @vic256 in https://github.com/mineral-dart/core/pull/105
- docs: Write related guild documentations by @LeadcodeDev in https://github.com/mineral-dart/core/pull/106
- feat: Add permission structure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/108
- feat: Added threads (only by message) by @PandaGuerrier in https://github.com/mineral-dart/core/pull/109
- feat: Added activities in GUILD_CREATE packet. by @PandaGuerrier in https://github.com/mineral-dart/core/pull/107
- feat: References by @PandaGuerrier in https://github.com/mineral-dart/core/pull/110
- feat: doc by @PandaGuerrier in https://github.com/mineral-dart/core/pull/111
- fix: Accept null guild features by @vic256 in https://github.com/mineral-dart/core/pull/112
- fix: permissions by @PandaGuerrier in https://github.com/mineral-dart/core/pull/113
- feat: commands (roles, users and channels) permissions by @PandaGuerrier in https://github.com/mineral-dart/core/pull/115
- feat: improved the DX for subcommands by @PandaGuerrier in https://github.com/mineral-dart/core/pull/114
- feat: implement discord features & improve commands by @LeadcodeDev in https://github.com/mineral-dart/core/pull/116
- feat: implement missing features by @LeadcodeDev in https://github.com/mineral-dart/core/pull/117
- Before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/118
- Before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/119
- feat: Implement snowflake timestamp by @vic256 in https://github.com/mineral-dart/core/pull/120
- fix: option can be null by @PandaGuerrier in https://github.com/mineral-dart/core/pull/121
- Added reaction events by @PandaGuerrier in https://github.com/mineral-dart/core/pull/122
- fix: delete interaction message by @PandaGuerrier in https://github.com/mineral-dart/core/pull/123
- feat: utils before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/124
- fix: allow nullables by @LeadcodeDev in https://github.com/mineral-dart/core/pull/125
- fix: guild create by @PandaGuerrier in https://github.com/mineral-dart/core/pull/126
- New release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/127
- feat: implement error handling by @LeadcodeDev in https://github.com/mineral-dart/core/pull/128
- feat: implement container by @LeadcodeDev in https://github.com/mineral-dart/core/pull/129
- feat: implement http service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/130
- feat: implement environment service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/131
- feat: implement logger service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/132
- feat: implement kernel and developer settings by @LeadcodeDev in https://github.com/mineral-dart/core/pull/133
- feat: implement http endpoint repositories by @LeadcodeDev in https://github.com/mineral-dart/core/pull/134
- feat: implement console by @LeadcodeDev in https://github.com/mineral-dart/core/pull/135
- feat: implement http rate limit by @abitofevrything in https://github.com/mineral-dart/core/pull/136
- fix: intents by @LeadcodeDev in https://github.com/mineral-dart/core/pull/138
- feat(events): event managing by @LeadcodeDev in https://github.com/mineral-dart/core/pull/139
- feat(serializers): implement api serializers by @LeadcodeDev in https://github.com/mineral-dart/core/pull/140
- feat: implement-hmr by @LeadcodeDev in https://github.com/mineral-dart/core/pull/141
- feat: enhance infrastructure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/152
- feat: implement-slash-commands-builder by @LeadcodeDev in https://github.com/mineral-dart/core/pull/155
- feat: implement-commands-domain by @PandaGuerrier in https://github.com/mineral-dart/core/pull/157
- feat(ioc): change ioc resolver from string to type by @LeadcodeDev in https://github.com/mineral-dart/core/pull/159
- feat(api): implement stage voice channels by @LeadcodeDev in https://github.com/mineral-dart/core/pull/164
- feat: enhance marshaller data structure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/168
- feat: implement command translations and command definition by @LeadcodeDev in https://github.com/mineral-dart/core/pull/173
- feat: implement command class by @LeadcodeDev in https://github.com/mineral-dart/core/pull/175
- Implement interaction methods by @PandaGuerrier in https://github.com/mineral-dart/core/pull/166
- fix: member not exist when ban by @LeadcodeDev in https://github.com/mineral-dart/core/pull/177
- Implement member methods by @LeadcodeDev in https://github.com/mineral-dart/core/pull/178
- feat: implement-components by @LeadcodeDev in https://github.com/mineral-dart/core/pull/182
- feat: implement components by @LeadcodeDev in https://github.com/mineral-dart/core/pull/189
- fix: multiple bugs by @PandaGuerrier in https://github.com/mineral-dart/core/pull/190
- Remove member from cache when ban by @PyGaVS in https://github.com/mineral-dart/core/pull/180
- feat: enhance serialization by @LeadcodeDev in https://github.com/mineral-dart/core/pull/195
- feat: implement thread events by @PandaGuerrier in https://github.com/mineral-dart/core/pull/196
- feat: implement server message methods by @LeadcodeDev in https://github.com/mineral-dart/core/pull/183
- feat: implement server methods by @DakioCode in https://github.com/mineral-dart/core/pull/199
- fix: missing server_id during member normalization in GuildMemberAddPacket by @ThibaultPointurier in https://github.com/mineral-dart/core/pull/201
- fix: address multiple issues and refactor role normalization logic by @ThibaultPointurier in https://github.com/mineral-dart/core/pull/203
- feat: implement cli by @LeadcodeDev in https://github.com/mineral-dart/core/pull/205
- fix: change id from server to guild in channel update packet by @LeadcodeDev in https://github.com/mineral-dart/core/pull/210
- fix: small problems by @PandaGuerrier in https://github.com/mineral-dart/core/pull/207
- feat(docs): finish documenting methods in server side api by @PandaGuerrier in https://github.com/mineral-dart/core/pull/214
- feat: implement global states by @LeadcodeDev in https://github.com/mineral-dart/core/pull/217
- feat: enhance dependencies injection by @LeadcodeDev in https://github.com/mineral-dart/core/pull/219
- feat: implement heartbeat failed 3 time by @LeadcodeDev in https://github.com/mineral-dart/core/pull/221
- feat: implement scaffolding structure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/222
- feat: server forum channel type by @LeadcodeDev in https://github.com/mineral-dart/core/pull/224
- fix: command role and member serialization by @LeadcodeDev in https://github.com/mineral-dart/core/pull/226
- feat: migrate structure serialization by @LeadcodeDev in https://github.com/mineral-dart/core/pull/228
- feat: implement ratelimit by @LeadcodeDev in https://github.com/mineral-dart/core/pull/229
- feat: implement reaction events by @LeadcodeDev in https://github.com/mineral-dart/core/pull/230
- feat: implement todo by @LeadcodeDev in https://github.com/mineral-dart/core/pull/232
- feat: implement interactive components by @LeadcodeDev in https://github.com/mineral-dart/core/pull/234
- feat: rework member roles by @LeadcodeDev in https://github.com/mineral-dart/core/pull/235
- feat: implement etf encoding by @LeadcodeDev in https://github.com/mineral-dart/core/pull/236
- fix: add message return type by @LeadcodeDev in https://github.com/mineral-dart/core/pull/241
- feat: enhance command manager by @LeadcodeDev in https://github.com/mineral-dart/core/pull/243
- fix: add missing 'inline' params in addField embed builder by @slabbdev in https://github.com/mineral-dart/core/pull/240
- feat: implement audit log events by @LeadcodeDev in https://github.com/mineral-dart/core/pull/245
- feat: implement component v2 message by @LeadcodeDev in https://github.com/mineral-dart/core/pull/246
- feat: implement-formdata-and-message-files by @LeadcodeDev in https://github.com/mineral-dart/core/pull/247
- feat: introduce invite events by @LeadcodeDev in https://github.com/mineral-dart/core/pull/248
- feat: migrate environment service to env_guard package by @LeadcodeDev in https://github.com/mineral-dart/core/pull/249
- feat: implement typing event by @LeadcodeDev in https://github.com/mineral-dart/core/pull/250
- feat: implements polls events by @PandaGuerrier in https://github.com/mineral-dart/core/pull/253
- feat: implement interactive component v2 by @LeadcodeDev in https://github.com/mineral-dart/core/pull/254
- feat: migrate to hmr package by @LeadcodeDev in https://github.com/mineral-dart/core/pull/261
- feat: implement message reaction remove all event by @PandaGuerrier in https://github.com/mineral-dart/core/pull/270
- fix: set serverId to nullable snowflake for private issues by @PandaGuerrier in https://github.com/mineral-dart/core/pull/272
- feat: implement auto moderation by @PandaGuerrier in https://github.com/mineral-dart/core/pull/274
- feat: implement automod event by @PandaGuerrier in https://github.com/mineral-dart/core/pull/276
- feat: createdAt getters by @DCodeProg in https://github.com/mineral-dart/core/pull/281
- fix: null channel id voices by @PandaGuerrier in https://github.com/mineral-dart/core/pull/279
- feat: added regex verification for name in commands by @PandaGuerrier in https://github.com/mineral-dart/core/pull/286
- feat: override toString method in User class for easy mention by @DCodeProg in https://github.com/mineral-dart/core/pull/287
- chore: remove unused import statements from automoderation rule packets by @DCodeProg in https://github.com/mineral-dart/core/pull/289
- chore: add export for voice state in API by @DCodeProg in https://github.com/mineral-dart/core/pull/292
- fix: audit logs causes crashs by @DCodeProg in https://github.com/mineral-dart/core/pull/293
- fix: add missing export for voice_move_event by @DCodeProg in https://github.com/mineral-dart/core/pull/294
- feat: add resolveServer method to voice state by @DCodeProg in https://github.com/mineral-dart/core/pull/295
- feat: add support for modal components by @DCodeProg in https://github.com/mineral-dart/core/pull/288
- fix: bind bot class to ioc services. by @PandaGuerrier in https://github.com/mineral-dart/core/pull/297
- feat: implement message gallery component attached files by @PandaGuerrier in https://github.com/mineral-dart/core/pull/298
- fix: resolve in GlobalStateManager instead of Service. by @PandaGuerrier in https://github.com/mineral-dart/core/pull/301
- chore: add createdAt getter to Interaction class by @DCodeProg in https://github.com/mineral-dart/core/pull/299
- feat: added member voices states from cache for voices by @PandaGuerrier in https://github.com/mineral-dart/core/pull/303
- 306 rework attachments in interaction for better dev by @PandaGuerrier in https://github.com/mineral-dart/core/pull/308
- refactor!: significant refactor of message and modal components by @DCodeProg in https://github.com/mineral-dart/core/pull/310
- feat: rerun ready event to prevent the non-existence of bot instance by @LeadcodeDev in https://github.com/mineral-dart/core/pull/312
- feat!: add VoiceConnect/Disconnect events and update voice event semantics by @DCodeProg in https://github.com/mineral-dart/core/pull/314
- feat: implement Intent system for gateway event subscriptions by @DCodeProg in https://github.com/mineral-dart/core/pull/317
- feat: add SubcommandDeclarationBuilder interface by @DCodeProg in https://github.com/mineral-dart/core/pull/315
- docs: add package example by @DCodeProg in https://github.com/mineral-dart/core/pull/320
- chore: update project dependencies by @DCodeProg in https://github.com/mineral-dart/core/pull/321

## New Contributors

- @abitofevrything made their first contribution in https://github.com/mineral-dart/core/pull/136
- @PyGaVS made their first contribution in https://github.com/mineral-dart/core/pull/180
- @DakioCode made their first contribution in https://github.com/mineral-dart/core/pull/199
- @slabbdev made their first contribution in https://github.com/mineral-dart/core/pull/240
- @DCodeProg made their first contribution in https://github.com/mineral-dart/core/pull/281

**Full Changelog**: https://github.com/mineral-dart/core/compare/v3.1.0...v4.0.0

# 4.1.0-dev.1

## Major Features

- Added a wide range of new Discord events: audit logs, invites, typing, polls, auto-moderation, auto-mod triggers, message reaction remove all.
- Full implementation of Components V2 + Interactive Components V2.
- Added support for modals and introduced a major refactor of message & modal components (breaking change).
- Migrated to the `hmr` package for hot-reload.
- Improved voice system: missing exports, `resolveServer`, and member voice states loaded from cache.
- Enhanced Command Manager + added regex validation for command names.
- Added `createdAt` getters across multiple entities.

## Internal Improvements

- Migrated the EnvironmentService to `env_guard`.
- Reworked attachments handling in interactions.
- Rerun of the ready event to ensure the bot instance always exists.
- Added several missing exports.

## Important Fixes

- Fixed crashes related to audit logs.
- Fixed missing `inline` parameter in embed addField.
- Fixed multiple voice-related issues (null channel ID, missing exports, nullable serverId).
- Fixed IoC binding issues (Bot binding + GlobalStateManager resolution).

# 4.0.0-dev.11

- Add `Message` as return type of `.send` and `.reply` methods

# 4.0.0-dev.10

- Rework member `Role` properties
- Enforce `Snowflake` type parsing
- Change `PermissionOverwrite`
- Add missing `thumbnail` property on `MessageEmbedBuilder`
- Implement `InteractiveDialog`, `InteractiveMenu`, `InteractiveButton`

# 4.0.0-dev.9

- Complete overhaul of the API data structures
- Continued implementation of API classes
- Added rate-limit management
- Implement `audit-log` event
- Implement message reaction events

# 4.0.0-dev.8

- Fix `Member` option in commands
- Fix `Role` option in commands

# 4.0.0-dev.7

- Add missing `LogLevel` enum in exports
- Fix parent channel as ServerChannel

# 4.0.0-dev.6

- Enhance architecture
- Move interfaces to dedicated domain
- Rename mixins
- Change `Dialog` methods builder
- Implement global states
- Migrate services passing in constructors to `ioc` resolver
- Add a reconnection treatment when the heartbeat is missed 3 times
- Implement multiple running strategies

# 4.0.0-dev.5

- Add event parameters
- Prepare integration with `mineral_cli`

# 4.0.0-dev.4

- Add server methods
- Add server events
- Fix missing `server_id` property (see [pull request](https://github.com/mineral-dart/core/pull/201))

# 4.0.0-dev.3

- Move core into src folder
- Add `api` import namespace
- Add `container` import namespace
- Add `events` import namespace
- Add `services` import namespace
- Add `utils` import namespace

# 4.0.0-dev.2

## What's Changed

- feat/enhance serialization by @LeadcodeDev in https://github.com/mineral-dart/core/pull/195
- Feat/implement thread events by @PandaGuerrier in https://github.com/mineral-dart/core/pull/196

## 4.0.0-dev.1

- Fix late initialization error by @PandaGuerrier in https://github.com/mineral-dart/core/pull/101
- feat: Improve some changes by @LeadcodeDev in https://github.com/mineral-dart/core/pull/102
- feat: Upgrade of CLI service and some changes by @LeadcodeDev in https://github.com/mineral-dart/core/pull/103
- add soundboard feature by @PandaGuerrier in https://github.com/mineral-dart/core/pull/104
- Fix: Lot of bug fixes (may refactoring) by @vic256 in https://github.com/mineral-dart/core/pull/105
- docs: Write related guild documentations by @LeadcodeDev in https://github.com/mineral-dart/core/pull/106
- feat: Add permission structure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/108
- Added threads (only by message) by @PandaGuerrier in https://github.com/mineral-dart/core/pull/109
- Added activities in GUILD_CREATE packet. by @PandaGuerrier in https://github.com/mineral-dart/core/pull/107
- feat: References by @PandaGuerrier in https://github.com/mineral-dart/core/pull/110
- Feat/doc by @PandaGuerrier in https://github.com/mineral-dart/core/pull/111
- fix: Accept null guild features by @vic256 in https://github.com/mineral-dart/core/pull/112
- Fix/permissions by @PandaGuerrier in https://github.com/mineral-dart/core/pull/113
- Feat: commands (roles, users and channels) permissions by @PandaGuerrier in https://github.com/mineral-dart/core/pull/115
- Improved the DX for subcommands by @PandaGuerrier in https://github.com/mineral-dart/core/pull/114
- feat: implement discord features & improve commands by @LeadcodeDev in https://github.com/mineral-dart/core/pull/116
- feat: implement missing features by @LeadcodeDev in https://github.com/mineral-dart/core/pull/117
- Before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/118
- Before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/119
- Feat: Implement snowflake timestamp by @vic256 in https://github.com/mineral-dart/core/pull/120
- Fix: option can be null by @PandaGuerrier in https://github.com/mineral-dart/core/pull/121
- Added reaction events by @PandaGuerrier in https://github.com/mineral-dart/core/pull/122
- Fix: delete interaction message by @PandaGuerrier in https://github.com/mineral-dart/core/pull/123
- Utils before release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/124
- fix: allow nullables by @LeadcodeDev in https://github.com/mineral-dart/core/pull/125
- Fix/guild create by @PandaGuerrier in https://github.com/mineral-dart/core/pull/126
- New release by @PandaGuerrier in https://github.com/mineral-dart/core/pull/127
- feat: implement error handling by @LeadcodeDev in https://github.com/mineral-dart/core/pull/128
- feat: implement container by @LeadcodeDev in https://github.com/mineral-dart/core/pull/129
- feat: implement http service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/130
- feat: implement environment service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/131
- feat: implement logger service by @LeadcodeDev in https://github.com/mineral-dart/core/pull/132
- feat: implement kernel and developer settings by @LeadcodeDev in https://github.com/mineral-dart/core/pull/133
- feat: implement http endpoint repositories by @LeadcodeDev in https://github.com/mineral-dart/core/pull/134
- feat: implement console by @LeadcodeDev in https://github.com/mineral-dart/core/pull/135
- feat: Implement http rate limit by @abitofevrything in https://github.com/mineral-dart/core/pull/136
- Fix/intents by @LeadcodeDev in https://github.com/mineral-dart/core/pull/138
- feat(events): event managing by @LeadcodeDev in https://github.com/mineral-dart/core/pull/139
- feat(serializers): implement api serializers by @LeadcodeDev in https://github.com/mineral-dart/core/pull/140
- feat/implement-hmr by @LeadcodeDev in https://github.com/mineral-dart/core/pull/141
- feat/enhance infrastructure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/152
- feat/implement-slash-commands-builder by @LeadcodeDev in https://github.com/mineral-dart/core/pull/155
- feat/implement-commands-domain by @PandaGuerrier in https://github.com/mineral-dart/core/pull/157
- feat(ioc): change ioc resolver from string to type by @LeadcodeDev in https://github.com/mineral-dart/core/pull/159
- feat(api): implement stage voice channels by @LeadcodeDev in https://github.com/mineral-dart/core/pull/164
- feat/enhance marshaller data structure by @LeadcodeDev in https://github.com/mineral-dart/core/pull/168
- feat/implement command translations and command definition by @LeadcodeDev in https://github.com/mineral-dart/core/pull/173
- feat/implement command class by @LeadcodeDev in https://github.com/mineral-dart/core/pull/175
- Implement interaction methods by @PandaGuerrier in https://github.com/mineral-dart/core/pull/166
- fix/member not exist when ban by @LeadcodeDev in https://github.com/mineral-dart/core/pull/177
- Implement member methods by @LeadcodeDev in https://github.com/mineral-dart/core/pull/178
- feat/implement-components by @LeadcodeDev in https://github.com/mineral-dart/core/pull/182
- feat/implement components by @LeadcodeDev in https://github.com/mineral-dart/core/pull/189
- Fix/multiple bugs by @PandaGuerrier in https://github.com/mineral-dart/core/pull/190
- remove member from cache when ban by @PyGaVS in https://github.com/mineral-dart/core/pull/180

## New Contributors

- @abitofevrything made their first contribution in https://github.com/mineral-dart/core/pull/136
- @PyGaVS made their first contribution in https://github.com/mineral-dart/core/pull/180

## 3.1.0

- Implement Invites
- Implement invite packets (create, delete)
- Implement many select menus (dynamic, user, role, channel, mentionable)
- Migrate of Discord component to builders (wait next release to allow constructor declaration)
- Improve `main.dart` file entrypoint
- Implement new package concept
- Fix message delete issue (no message when resolving from message id)

## 3.0.0

- Implement cli & refactor
- Implement new features
- Assign true templates
- Improve core
- Add commands git
- Implement Attachments
- Channel not initialized
- Implement http builder & split http service
- Edit attachments in messages
- Implement message bulk delete
- Improve cache
- Interaction and commands in dm channels
- Improve users

## 2.6.2

- Fix bad guild id
- Remove nullable content of `Message`

## 2.6.1

- Remove `late` keyword & refactor
- Improve `ButtonInteration` access with getters

## 2.6.0

- Remove mixins to public access
- Add `createdAt` and `updatedAt` to `Message`
- Add correct message type from `fetch()`

## 2.5.0

- Add `make:service`
- Add `<String>.equals(value)`
- Remove String formatters and implement Recase

## 2.4.1

- Fix wrong template (make:event)
- Fix wrong template (make:state)

## 2.4.0

- Redesign of the order guest
- Implemented the new CLI from `mineral_cli`.
- Removing dependencies using `ffi`
- Refactor application
- Move managers to services

## 2.3.1

- Fix bad User avatar decoration type
- Improve `category.create()` return type
- Make allow and deny to no required params

## 2.3.0

- Improve context menu declaration
- Fix bad state matching

## 2.2.0

- Add plugins access to the `MineralContext`

## 2.1.0

- Migrate environment to dedicated package

## 2.0.0 - Release

- Improve accessibility
- Implement lasted Discord updates
- Move decorators to fully generics
- Improve collections key matching (thanks generics)
- Move framework context to dedicated mixin `MineralContext`
- Move ioc accessibility to dedicated mixin `Container`
- Standardized packages entrypoints
- Add executable compile feature
- More..

## 1.2.1

- Fix wrong userId key into interactions

## 1.2.0

- Implement `setDefaultReactionEmoji` method
- Implement `setTags` method
- Implement `setDefaultRateLimit` method

## 1.1.0

- Implement forum channels

## 1.0.8 - 1.0.9

- Add missing return

## 1.0.7

- Implement `unban` method
- Improve voice member

## 1.0.6

- Fix CategoryChannel cast
- Improve `nickname` getter, it returns the username if nickname is not defined
- Implement `getOrFail` and `getOr` methods on Environment

## 1.0.5

- Fix missing examples

## 1.0.4

- Fix badge url

## 1.0.3

- Improve `dart analyse` to get 100%
- Generate api documentation

## 1.0.2

- Write documentation examples

## 1.0.1

- Improve readme shields
- Improve `dart analyse` to get 100%
- Remove unimplemented code

## 1.0.0 Pre-release

- Initialize mineral framework project
