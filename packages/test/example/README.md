# Examples

Each file holds the listener of a bot, its test shows how `mineral_test` checks it.

| Listener                                           | Test                                                   | Shows                                             |
| -------------------------------------------------- | ------------------------------------------------------ | ------------------------------------------------- |
| [ping_command](src/ping_command.dart)              | [ping_command_test](ping_command_test.dart)            | replies, option parsing, error capture            |
| [welcome_listener](src/welcome_listener.dart)      | [welcome_listener_test](welcome_listener_test.dart)    | a message sent when a member joins                |
| [auto_role_listener](src/auto_role_listener.dart)  | [auto_role_test](auto_role_test.dart)                  | a role given on join, and the state of the member |
| [mod_command](src/mod_command.dart)                | [ban_command_test](ban_command_test.dart)              | authorization, ephemeral replies, a ban           |
| [poll_buttons](src/poll_buttons.dart)              | [poll_button_test](poll_button_test.dart)              | a button, then a modal, then a reply              |

Run them with `dart test example`.
