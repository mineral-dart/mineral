# Interactions over HTTP

## Goal

A bot that only has commands and components runs without a gateway connection:
Discord sends each interaction to an HTTP endpoint, and the same handlers
receive it.

## Context

Issue #747. Discord sends the interactions either to the gateway or to the
*Interactions Endpoint URL* of the application, never to both. A request is
signed with Ed25519. Discord also sends invalid signatures on purpose and
removes the URL of an endpoint that accepts them.

A bot that receives an interaction over HTTP can answer with a request to
`/interactions/{id}/{token}/callback`, like a bot on the gateway. It then closes
the HTTP request of Discord with a `202` and no body. Mineral does this: no
handler and no part of the REST client changes.

## Invariants

- A request with a missing or invalid signature gets a `401` and reaches no
  handler. [test]
- The signature is checked on the bytes received, before they are decoded.
  [test]
- A body over 1 MiB is refused before the check, so that nobody can fill the
  memory without a valid signature. [test]
- The bot opens no gateway connection, and asks for no gateway URL. [test]
- What needs the gateway throws an error that says so, instead of waiting for an
  answer that cannot arrive. [test]
- `ClientBuilder.build()` stays synchronous. [type]

## Out of scope

- TLS. The bot runs behind a proxy, an ingress or a tunnel.
- The answer in the body of the HTTP response.
- Platforms that stop the process once the response is sent: the handler runs
  after the `202`.
- A cache. No event keeps it up to date, so `build()` refuses it.
- The webhook events of Discord.
- A guild that adds the bot while it runs: its guild commands are registered at
  the next start. Global commands are not concerned.

## Design

`ClientBuilder.receiveInteractionsOverHttp({int port = 8080, Object? address})`
replaces the gateway.

`InteractionEndpoint` implements `WebsocketOrchestratorContract`, the source of
events of the kernel. At startup it:

1. reads `/users/@me`, `/applications/@me` and `/users/@me/guilds`;
2. opens the HTTP server;
3. gives the packet listener a `READY` made from these answers, so that the
   global commands are registered and the `ready` handlers run as usual;
4. registers the guild commands, without waiting for the end.

The public key is the `verify_key` of the application: there is nothing to
configure.

| Request | Response |
| --- | --- |
| Not a `POST` | `405` |
| Body over 1 MiB | `413` |
| Body not received after 5 seconds | `408` |
| Missing or invalid signature | `401` |
| Signed, but not a JSON object | `400` |
| `PING` | `200`, `{"type":1}` |
| Any other interaction | `202`, then the handlers run |

`INTENT` is not needed. The intents count as 0, so the bot warns at startup
about each event handler that will never be called.

The signature is checked by `cryptography`: `dart:io` has no Ed25519, and the
package is the most used one, from a verified publisher. A check takes 2.4 ms.

## Acceptance

1. A signed command reaches its handler, and the reply goes to the callback
   endpoint.
2. A signed `PING` gets `{"type":1}`.
3. A request with a changed body, another key, or no signature gets a `401`.
4. The global and the guild commands are registered at startup.
5. An invalid token makes `init()` throw a `TokenException`.
6. `client.health.isReady` is true once the endpoint is open.
7. `client.dispose()` closes the port.
8. `bot.setPresence()` throws, and says that it needs the gateway.
9. `build()` refuses a cache.

## Risks

- A request can be replayed by someone who already read it. TLS prevents this,
  and Discord accepts one answer per interaction. The timestamp is not compared
  with the clock: a wrong clock would refuse every request, and Discord would
  remove the URL.
