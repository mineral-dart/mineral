import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:test/test.dart';

import '../helpers/fake_http_client.dart';
import 'helpers/packet_harness.dart';

typedef _Json = Map<String, dynamic>;

const _guild = '100000000000000001';
const _user = '200000000000000001';
const _otherUser = '200000000000000002';
const _channel = '300000000000000001';
const _otherChannel = '300000000000000002';
const _role = '500000000000000001';

_Json _userJson(String id) => {
  'id': id,
  'username': 'user$id',
  'discriminator': '0',
  'global_name': null,
  'avatar': null,
  'public_flags': 0,
};

_Json _memberJson(String id) => {
  'user': _userJson(id),
  'nick': null,
  'avatar': null,
  'roles': <String>[],
  'joined_at': '2024-01-15T10:20:30.000000+00:00',
  'premium_since': null,
  'communication_disabled_until': null,
  'pending': false,
  'deaf': false,
  'mute': false,
  'flags': 0,
  'permissions': '4',
};

_Json _roleJson(String id) => {
  'id': id,
  'name': 'role$id',
  'color': 0,
  'hoist': false,
  'position': 1,
  'permissions': '0',
  'managed': false,
  'mentionable': false,
  'flags': 0,
};

final _Json _guildJson = {
  'id': _guild,
  'name': 'Mineral',
  'owner_id': _user,
  'features': <String>[],
  'verification_level': 0,
  'default_message_notifications': 0,
  'explicit_content_filter': 0,
  'mfa_level': 0,
  'system_channel_flags': 0,
  'premium_tier': 0,
  'premium_progress_bar_enabled': false,
  'preferred_locale': 'en-US',
  'nsfw_level': 0,
};

Object _discord(RequestContract request) =>
    switch (request.url.path.split('/')) {
      [..., 'members', final id] => _memberJson(id),
      [..., 'roles', final id] => _roleJson(id),
      [..., 'roles'] => [_roleJson(_role)],
      [..., 'channels'] => <dynamic>[],
      [..., 'channels', final id] => {
        'id': id,
        'type': 0,
        'guild_id': _guild,
        'name': 'general',
        'position': 0,
        'permission_overwrites': <dynamic>[],
      },
      _ => _guildJson,
    };

_Json _interaction(InteractionType type, _Json data, {String by = _user}) => {
  'id': '786008729715212338',
  'application_id': '775799577604522054',
  'type': type.value,
  'token': 'interaction-token',
  'version': 1,
  'data': data,
  'context': 0,
  'channel_id': _channel,
  'guild_id': _guild,
  'guild': {'id': _guild, 'locale': 'en-US', 'features': <String>[]},
  'member': _memberJson(by),
};

_Json _message(
  String content, {
  String by = _user,
  String channel = _channel,
  _Json extra = const {},
}) => {
  'id': '600000000000000001',
  'type': 0,
  'channel_id': channel,
  'guild_id': _guild,
  'author': _userJson(by),
  'content': content,
  'timestamp': '2024-01-01T00:00:00.000Z',
  'edited_timestamp': null,
  'tts': false,
  'mention_everyone': false,
  'mentions': <dynamic>[],
  'mention_roles': <dynamic>[],
  'attachments': <dynamic>[],
  'embeds': <dynamic>[],
  'pinned': false,
  ...extra,
};

_Json _component(
  ComponentType type,
  String customId, {
  String by = _user,
  _Json data = const {},
}) => {
  ..._interaction(InteractionType.messageComponent, {
    'component_type': type.value,
    'custom_id': customId,
    ...data,
  }, by: by),
  'message': _message('question'),
};

_Json _click(String customId, {String by = _user}) =>
    _component(ComponentType.button, customId, by: by);

final class _Button implements InteractiveButton {
  int clicks = 0;

  @override
  String get customId => 'setup:{choice}';

  @override
  Button build() => Button.primary(customId, label: 'Setup');

  @override
  void handle(ButtonContext ctx) => clicks++;
}

void main() {
  late PacketHarness harness;
  late List<Object?> answers;

  setUp(() {
    harness = PacketHarness(http: FakeHttpClient(const [], _discord));
    answers = [];
  });

  Future<void> run(Future<Object?> Function(CommandContext ctx) ask) async {
    harness.commands.commandsHandler
      ..clear()
      ..add(
        CommandRegistration(
          name: 'setup',
          kind: CommandKind.chatInput,
          handler: (CommandContext ctx, CommandOptions _) async =>
              answers.add(await ask(ctx)),
          declaredOptions: [],
        ),
      );
    await harness.send(
      PacketType.interactionCreate,
      _interaction(InteractionType.applicationCommand, {
        'id': '771825006014889984',
        'name': 'setup',
        'type': 1,
        'options': <dynamic>[],
      }),
    );
  }

  Future<void> receive(_Json message) =>
      harness.send(PacketType.messageCreate, message);

  Future<void> interact(_Json payload) =>
      harness.send(PacketType.interactionCreate, payload);

  group('waitForMessage', () {
    test('gives the next message of the user in the channel', () async {
      await run((ctx) => ctx.waitForMessage());
      expect(answers, isEmpty);

      await receive(_message('not me', by: _otherUser));
      await receive(_message('elsewhere', channel: _otherChannel));
      expect(answers, isEmpty);

      await receive(_message('My event'));
      expect((answers.single as BaseMessage).content, 'My event');
      expect(harness.kernel.runtimeState.waits.count, 0);
    });

    test('takes a reply, and skips the messages nobody wrote', () async {
      await run((ctx) => ctx.waitForMessage(fromAnyone: true));

      await receive(_message('pinned', extra: {'type': 6}));
      await receive(_message('webhook', extra: {'webhook_id': '1'}));
      await receive(
        _message(
          'bot',
          extra: {
            'author': {..._userJson(_otherUser), 'bot': true},
          },
        ),
      );
      expect(answers, isEmpty);

      await receive(_message('reply', by: _otherUser, extra: {'type': 19}));
      expect((answers.single as BaseMessage).content, 'reply');
    });

    test('skips what `where` refuses, and throws what it throws', () async {
      await run(
        (ctx) => ctx.waitForMessage(
          where: (message) => int.parse(message.content) > 10,
        ),
      );
      await receive(_message('5'));
      expect(answers, isEmpty);
      await receive(_message('50'));
      expect((answers.single as BaseMessage).content, '50');

      final failures = <Object>[];
      harness.commands.onCommandError = (failure) =>
          failures.add(failure.error);
      await run(
        (ctx) => ctx.waitForMessage(
          where: (message) => int.parse(message.content) > 10,
        ),
      );
      await receive(_message('ten'));
      expect(failures.single, isA<FormatException>());
    });

    test('leaves the message to the handlers of the event', () async {
      final received = <String>[];
      harness.on(
        Event.guildMessageCreate,
        (GuildMessageCreateArgs p) => received.add(p.message.content),
      );

      await run((ctx) => ctx.waitForMessage());
      await receive(_message('both'));

      expect(answers, hasLength(1));
      expect(received, ['both']);
    });

    test('gives null after the timeout', () async {
      await run(
        (ctx) => ctx.waitForMessage(timeout: const Duration(milliseconds: 10)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(answers, [null]);
      expect(harness.kernel.runtimeState.waits.count, 0);
    });

    test('the most recent wait gets the message', () async {
      await run((ctx) async => ('first', await ctx.waitForMessage()));
      await run((ctx) async => ('second', await ctx.waitForMessage()));

      await receive(_message('a'));
      expect(
        [for (final a in answers) (a! as (String, Object?)).$1],
        ['second'],
      );

      await receive(_message('b'));
      expect(answers, hasLength(2));
    });
  });

  group('waitForButton', () {
    test('takes the click before the registered button', () async {
      final button = _Button();
      harness.components.register(button);
      final events = <Object>[];
      harness.on(Event.guildButtonClick, events.add);

      await run((ctx) => ctx.waitForButton('setup:{choice}'));
      await interact(_click('other:yes'));
      expect(answers, isEmpty);

      await interact(_click('setup:yes'));
      expect((answers.single as ButtonContext).customId, 'setup:yes');
      expect(button.clicks, 0);
      expect(events, hasLength(1), reason: 'only the click on other:yes');

      await interact(_click('setup:yes'));
      expect(button.clicks, 1);
    });

    test('leaves the click of another user to the registered button', () async {
      final button = _Button();
      harness.components.register(button);

      await run((ctx) => ctx.waitForButton('setup:{choice}'));
      await interact(_click('setup:yes', by: _otherUser));

      expect(answers, isEmpty);
      expect(button.clicks, 1);
    });

    test('fromAnyone takes the click of another user', () async {
      await run((ctx) => ctx.waitForButton('setup:{choice}', fromAnyone: true));
      await interact(_click('setup:yes', by: _otherUser));

      final click = answers.single as ButtonContext;
      expect(click.member!.id, Snowflake(_otherUser));
    });

    test('a handler can wait again from the click', () async {
      await run((ctx) async {
        final click = await ctx.waitForButton('one');
        return click!.waitForButton('two');
      });

      await interact(_click('one'));
      expect(answers, isEmpty);
      await interact(_click('two'));
      expect((answers.single as ButtonContext).customId, 'two');
    });
  });

  group('waitForSelect', () {
    test('gives the choices of a text menu', () async {
      final events = <Object>[];
      harness.on(Event.guildTextSelect, events.add);

      await run((ctx) => ctx.waitForSelect<String>('size'));
      await interact(
        _component(
          ComponentType.textSelectMenu,
          'size',
          data: {
            'values': ['s', 'm'],
          },
        ),
      );

      final answer = answers.single as SelectAnswer<String>;
      expect(answer.values, ['s', 'm']);
      expect(answer.ctx.customId, 'size');
      expect(events, isEmpty);
    });

    test('gives the roles of a role menu', () async {
      await run((ctx) => ctx.waitForSelect<Role>('role'));
      await interact(
        _component(
          ComponentType.roleSelectMenu,
          'role',
          data: {
            'values': [_role],
            'resolved': {
              'roles': {_role: _roleJson(_role)},
            },
          },
        ),
      );

      final answer = answers.single as SelectAnswer<Role>;
      expect(answer.values.single.id, Snowflake(_role));
    });

    test('fails when the type is not the one of the menu', () async {
      final failures = <Object>[];
      harness.commands.onCommandError = (failure) =>
          failures.add(failure.error);

      await run((ctx) => ctx.waitForSelect<Role>('size'));
      await interact(
        _component(
          ComponentType.textSelectMenu,
          'size',
          data: {
            'values': ['s'],
          },
        ),
      );

      expect(failures.single, isA<TypeError>());
    });
  });

  test('disposing the client ends the waits', () async {
    await run((ctx) => ctx.waitForButton('never'));
    unawaited(harness.kernel.dispose());
    await pumpEventQueue();

    expect(answers, [null]);
    expect(
      harness.kernel.runtimeState.waits.open<Object>(
        (_) => true,
        timeout: Duration.zero,
      ),
      throwsStateError,
    );
  });
}
