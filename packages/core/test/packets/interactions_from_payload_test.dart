import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/services.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_http_client.dart';
import 'helpers/packet_harness.dart';

typedef _Json = Map<String, dynamic>;

const _guild = '100000000000000001';
const _invoker = '200000000000000001';
const _target = '200000000000000002';
const _channel = '300000000000000001';
const _otherChannel = '300000000000000002';
const _dmChannel = '300000000000000003';
const _role = '500000000000000001';
const _oldRole = '500000000000000002';
const _message = '600000000000000001';

const _guildPath = 'guilds/$_guild';
const _channelPath = 'channels/$_channel';
const _targetPath = '$_guildPath/members/$_target';

_Json _userJson(String id, {String? banner}) => {
  'id': id,
  'username': 'user$id',
  'discriminator': '0',
  'global_name': null,
  'avatar': null,
  'public_flags': 0,
  'banner': ?banner,
};

_Json _partialMemberJson({List<String> roles = const [_role]}) => {
  'nick': null,
  'avatar': null,
  'roles': roles,
  'joined_at': '2024-01-15T10:20:30.000000+00:00',
  'premium_since': null,
  'communication_disabled_until': null,
  'pending': false,
  'flags': 0,
  'permissions': '4',
};

_Json _memberJson(String id, {List<String> roles = const [_role]}) => {
  ..._partialMemberJson(roles: roles),
  'user': _userJson(id),
  'deaf': false,
  'mute': false,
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

_Json _guildJson() => {
  'id': _guild,
  'name': 'Mineral',
  'owner_id': _invoker,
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

_Json _channelJson(String id) => {
  'id': id,
  'type': 0,
  'guild_id': _guild,
  'name': 'general',
  'position': 0,
  'permission_overwrites': <dynamic>[],
};

_Json _dmChannelJson() => {
  'id': _dmChannel,
  'type': 1,
  'recipients': [_userJson(_invoker)],
};

_Json _messageJson({_Json extra = const {}}) => {
  'id': _message,
  'type': 0,
  'channel_id': _channel,
  'author': _userJson(_target),
  'content': 'hello',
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

Object _discord(RequestContract request) {
  final path = _path(request);
  if (path.endsWith('/callback')) {
    return <String, dynamic>{};
  }
  return switch (path.split('/')) {
    [..., 'members', final id] => _memberJson(id),
    [..., 'roles', final id] => _roleJson(id),
    [..., 'roles'] => [_roleJson(_role), _roleJson(_oldRole)],
    [..., 'users', final id] => _userJson(id),
    [..., 'channels'] => [_channelJson(_channel), _channelJson(_otherChannel)],
    [..., 'channels', _dmChannel] => _dmChannelJson(),
    [..., 'channels', final id] => _channelJson(id),
    _ => _guildJson(),
  };
}

String _path(RequestContract request) =>
    request.url.path.replaceFirst(RegExp('^/?(api/v10/)?'), '');

_Json _interaction(
  InteractionType type,
  _Json data, {
  bool dm = false,
  _Json extra = const {},
}) => {
  'id': '786008729715212338',
  'application_id': '775799577604522054',
  'type': type.value,
  'token': 'interaction-token',
  'version': 1,
  'data': data,
  if (dm) ...{
    'context': 1,
    'channel_id': _dmChannel,
    'user': _userJson(_invoker),
  } else ...{
    'context': 0,
    'channel_id': _channel,
    'guild_id': _guild,
    'guild': {'id': _guild, 'locale': 'en-US', 'features': <String>[]},
    'member': _memberJson(_invoker),
  },
  ...extra,
};

final _Json _resolved = {
  'users': {_target: _userJson(_target)},
  'members': {_target: _partialMemberJson()},
  'roles': {_role: _roleJson(_role)},
};

_Json _command(
  List<_Json> options, {
  bool dm = false,
  bool withResolved = true,
}) => _interaction(.applicationCommand, {
  'id': '771825006014889984',
  'name': 'run',
  'type': 1,
  'options': options,
  if (withResolved) 'resolved': _resolved,
}, dm: dm);

_Json _menuCommand(int type, String target, _Json resolved) =>
    _interaction(.applicationCommand, {
      'id': '771825006014889984',
      'name': 'run',
      'type': type,
      'target_id': target,
      'resolved': resolved,
    });

_Json _autocomplete() => _interaction(.applicationCommandAutocomplete, {
  'id': '771825006014889984',
  'name': 'find',
  'type': 1,
  'options': [
    {'name': 'query', 'type': 3, 'value': 'a', 'focused': true},
  ],
});

_Json _component(ComponentType type, _Json data, {bool dm = false}) =>
    _interaction(
      .messageComponent,
      {'component_type': type.value, 'custom_id': 'it', ...data},
      dm: dm,
      extra: {
        'message': _messageJson(
          extra: {
            'interaction_metadata': {'id': '1', 'type': 2},
            'components': [
              {
                'type': 1,
                'components': [
                  {'type': 2, 'style': 1, 'custom_id': 'it', 'label': 'It'},
                ],
              },
            ],
          },
        ),
      },
    );

final _modalSelectTypes = {
  'user_select': ComponentType.userSelectMenu.value,
  'role_select': ComponentType.roleSelectMenu.value,
  'mentionable_select': ComponentType.mentionableSelectMenu.value,
};

_Json _modal(Map<String, List<String>> selects, {bool dm = false}) =>
    _interaction(.modal, {
      'custom_id': 'it',
      'resolved': _resolved,
      'components': [
        for (final MapEntry(:key, :value) in selects.entries)
          {
            'type': 18,
            'component': {
              'type': _modalSelectTypes[key],
              'custom_id': key,
              'values': value,
            },
          },
        {
          'type': 18,
          'component': {'type': 4, 'custom_id': 'text', 'value': 'hello'},
        },
      ],
    }, dm: dm);

_Json _option(String name, CommandOptionType type, String value) => {
  'name': name,
  'type': type.value,
  'value': value,
};

final _memberOption = _option('member', .user, _target);
final _roleOption = _option('role', .role, _role);
final _channelOption = _option('channel', .channel, _otherChannel);

const _Json _pickedChannel = {
  'values': [_otherChannel],
  'resolved': {
    'channels': {
      _otherChannel: {'id': _otherChannel, 'type': 0, 'name': 'general'},
    },
  },
};

final class _Bot._(final PacketHarness harness) {
  final List<Object?> received = [];

  factory({
    CacheProviderContract? cache,
    FutureOr<Object> Function(RequestContract request) respond = _discord,
  }) {
    final bot = _Bot._(
      PacketHarness(cache: cache, http: FakeHttpClient(const [], respond)),
    );
    for (final kind in [
      CommandKind.chatInput,
      CommandKind.user,
      CommandKind.message,
    ]) {
      bot.harness.commands.commandsHandler.add(
        CommandRegistration(
          name: 'run',
          kind: kind,
          handler: (CommandContext ctx, CommandOptions options) =>
              bot.received.addAll([ctx, options]),
          declaredOptions: [],
        ),
      );
    }
    bot.harness.commands.addCommand(
      CommandDeclarationBuilder()
        ..setName('find')
        ..setDescription('Find something')
        ..addOption(
          Option.string(
            name: 'query',
            description: 'The query',
            autocomplete: true,
            onAutocomplete: (ctx) {
              bot.received.add(ctx);
              return [];
            },
          ),
        )
        ..setHandle((GuildCommandContext ctx, CommandOptions options) {}),
    );
    return bot
      .._on(.guildButtonClick, (GuildButtonClickArgs p) => [p.ctx])
      .._on(.privateButtonClick, (PrivateButtonClickArgs p) => [p.ctx])
      .._on(
        .guildModalSubmit,
        (GuildModalSubmitArgs p) => [p.ctx, p.data.toMap()],
      )
      .._on(
        .privateModalSubmit,
        (PrivateModalSubmitArgs p) => [p.ctx, p.data.toMap()],
      )
      .._on(.guildMemberSelect, (GuildMemberSelectArgs p) => [p.ctx, p.members])
      .._on(.privateUserSelect, (PrivateUserSelectArgs p) => [p.ctx, p.users])
      .._on(.guildRoleSelect, (GuildRoleSelectArgs p) => [p.ctx, p.roles])
      .._on(
        .guildMentionableSelect,
        (GuildMentionableSelectArgs p) => [p.ctx, p.mentionables],
      )
      .._on(
        .guildChannelSelect,
        (GuildChannelSelectArgs p) => [p.ctx, p.channels],
      );
  }

  void _on<T>(Event event, List<Object?> Function(T args) read) =>
      harness.on(event, (T args) => received.addAll(read(args)));

  List<String> get requests => [
    for (final request in harness.http.requests)
      if (!_path(request).endsWith('/callback')) _path(request),
  ];

  Future<void> send(_Json payload) => harness.send(.interactionCreate, payload);

  T get<T>() => received.whereType<T>().single;
}

Future<FakeCacheProvider> _seededCache({
  List<String> roles = const [_role],
}) async {
  final cache = FakeCacheProvider();
  final serializers = PacketHarness(cache: cache).marshaller.serializers;
  await serializers.guild.normalize(_guildJson());
  for (final id in [_role, _oldRole]) {
    await serializers.role.normalize({..._roleJson(id), 'guild_id': _guild});
  }
  for (final id in [_channel, _otherChannel]) {
    await serializers.channels.normalize(_channelJson(id));
  }
  await serializers.channels.normalize(_dmChannelJson());
  for (final id in [_invoker, _target]) {
    await serializers.user.normalize(_userJson(id, banner: 'banner'));
    await serializers.member.normalize({
      ..._memberJson(id, roles: roles),
      'guild_id': _guild,
    });
  }
  return cache;
}

final class const _Case(
  final String name,
  final _Json Function() payload,
  final Set<String> requests,
  final void Function(_Bot bot) verify,
);

final _cases = [
  _Case('slash command', () => _command([]), {}, (bot) {
    final ctx = bot.get<GuildCommandContext>();
    expect(ctx.member.id.value, _invoker);
    expect(ctx.member.guildId.value, _guild);
    expect(ctx.guildId.value, _guild);
    expect(ctx.channelId?.value, _channel);
  }),
  _Case(
    'slash command with user and role options',
    () => _command([_memberOption, _roleOption]),
    {},
    (bot) {
      final options = bot.get<CommandOptions>();
      final member = options.require<Member>('member');
      expect(member.id.value, _target);
      expect(member.username, 'user$_target');
      expect(member.guildId.value, _guild);
      final role = options.require<Role>('role');
      expect(role.id.value, _role);
      expect(role.name, 'role$_role');
    },
  ),
  _Case(
    'slash command with options missing from the resolved data',
    () => _command([_memberOption, _roleOption], withResolved: false),
    {_targetPath, '$_guildPath/roles/$_role'},
    (bot) {
      final options = bot.get<CommandOptions>();
      expect(options.require<Member>('member').id.value, _target);
      expect(options.require<Role>('role').id.value, _role);
    },
  ),
  _Case(
    'slash command with a channel option',
    () => _command([_channelOption]),
    {'channels/$_otherChannel'},
    (bot) => expect(
      bot.get<CommandOptions>().require<Channel>('channel').id.value,
      _otherChannel,
    ),
  ),
  _Case(
    'slash command in a DM',
    () => _command([_memberOption], dm: true),
    {},
    (bot) {
      expect(bot.get<GlobalCommandContext>().user.id.value, _invoker);
      expect(
        bot.get<CommandOptions>().require<User>('member').id.value,
        _target,
      );
    },
  ),
  _Case('user context menu', () => _menuCommand(2, _target, _resolved), {}, (
    bot,
  ) {
    final ctx = bot.get<UserCommandContext>();
    expect(ctx.user.id.value, _invoker);
    expect(ctx.member?.id.value, _invoker);
    expect(ctx.target.id.value, _target);
    expect(ctx.targetMember?.id.value, _target);
    expect(ctx.guildId?.value, _guild);
  }),
  _Case(
    'message context menu',
    () => _menuCommand(3, _message, {
      'messages': {_message: _messageJson()},
    }),
    {},
    (bot) {
      final ctx = bot.get<MessageCommandContext>();
      expect(ctx.user.id.value, _invoker);
      expect(ctx.member?.id.value, _invoker);
      expect(ctx.target.id.value, _message);
      expect(ctx.guildId?.value, _guild);
    },
  ),
  _Case('autocomplete', _autocomplete, {}, (bot) {
    final ctx = bot.get<AutocompleteContext>();
    expect(ctx.member?.id.value, _invoker);
    expect(ctx.guildId?.value, _guild);
  }),
  _Case(
    'button',
    () => _component(.button, const {}),
    {},
    (bot) => expect(bot.get<GuildButtonContext>().member.id.value, _invoker),
  ),
  _Case(
    'button in a DM',
    () => _component(.button, const {}, dm: true),
    {},
    (bot) => expect(bot.get<PrivateButtonContext>().authorId?.value, _invoker),
  ),
  _Case(
    'modal',
    () => _modal({}),
    {},
    (bot) => expect(bot.get<GuildModalContext>().member.id.value, _invoker),
  ),
  _Case(
    'modal with user, role and mentionable selects',
    () => _modal({
      'user_select': [_target],
      'role_select': [_role],
      'mentionable_select': [_target, _role],
    }),
    {},
    (bot) {
      final data = bot.get<Map<String, dynamic>>();
      expect(data['user_select'], [isA<Member>()]);
      expect(data['role_select'], [isA<Role>()]);
      expect(data['mentionable_select'], [isA<Member>(), isA<Role>()]);
    },
  ),
  _Case(
    'modal in a DM',
    () => _modal({
      'user_select': [_target],
    }, dm: true),
    {},
    (bot) {
      expect(bot.get<PrivateModalContext>().user.id.value, _invoker);
      expect(bot.get<Map<String, dynamic>>()['user_select'], [isA<User>()]);
    },
  ),
  _Case(
    'user select',
    () => _component(.userSelectMenu, {
      'values': [_target],
      'resolved': _resolved,
    }),
    {},
    (bot) => expect(bot.get<List<Member>>().single.id.value, _target),
  ),
  _Case(
    'user select in a DM',
    () => _component(.userSelectMenu, {
      'values': [_target],
      'resolved': _resolved,
    }, dm: true),
    {},
    (bot) => expect(bot.get<List<User>>().single.id.value, _target),
  ),
  _Case(
    'role select',
    () => _component(.roleSelectMenu, {
      'values': [_role],
      'resolved': _resolved,
    }),
    {},
    (bot) => expect(bot.get<List<Role>>().single.id.value, _role),
  ),
  _Case(
    'channel select',
    () => _component(.channelSelectMenu, _pickedChannel),
    {'channels/$_otherChannel'},
    (bot) =>
        expect(bot.get<List<GuildChannel>>().single.id.value, _otherChannel),
  ),
  _Case(
    'mentionable select',
    () => _component(.mentionableSelectMenu, {
      'values': [_target, _role],
      'resolved': _resolved,
    }),
    {},
    (bot) => expect(bot.received.last, [isA<User>(), isA<Role>()]),
  ),
];

void main() {
  for (final entry in _cases) {
    test('${entry.name}: requests only what the payload lacks', () async {
      final bot = _Bot();

      await bot.send(entry.payload());

      expect(bot.harness.logger.errors, isEmpty);
      entry.verify(bot);
      expect(bot.requests, unorderedEquals(entry.requests));
    });

    test('${entry.name}: requests nothing with a filled cache', () async {
      final bot = _Bot(cache: await _seededCache());

      await bot.send(entry.payload());

      expect(bot.harness.logger.errors, isEmpty);
      entry.verify(bot);
      expect(bot.requests, isEmpty);
    });
  }

  for (final entry in _cases.where((c) => c.requests.length > 1)) {
    test('${entry.name}: sends its requests together', () async {
      final gate = Completer<void>();
      final bot = _Bot(
        respond: (request) async {
          await gate.future;
          return _discord(request);
        },
      );

      await bot.send(entry.payload());

      expect(bot.requests, unorderedEquals(entry.requests));
      expect(bot.received, isEmpty);

      gate.complete();
      await pumpEventQueue();
      entry.verify(bot);
    });
  }

  test('the invoking member has the roles and permissions of the payload, not '
      'of the cache', () async {
    final bot = _Bot(cache: await _seededCache(roles: [_oldRole]));

    await bot.send(_command([_memberOption]));

    final member = bot.get<GuildCommandContext>().member;
    expect(member.roles.currentIds, [Snowflake.parse(_role)]);
    expect(member.permissions.has(.banMembers), isTrue);
    expect(
      bot.get<CommandOptions>().require<Member>('member').roles.currentIds,
      [Snowflake.parse(_role)],
    );
  });

  for (final payload in [
    () => _command([_memberOption, _roleOption]),
    () => _menuCommand(2, _target, _resolved),
    () => _modal({
      'user_select': [_target],
    }, dm: true),
  ]) {
    test('members, users and roles of an interaction are not written to the '
        'cache', () async {
      final cache = await _seededCache(roles: [_oldRole]);
      final before = Map.of(cache.store);
      final bot = _Bot(cache: cache);

      await bot.send(payload());

      expect(bot.received, isNotEmpty);
      expect(cache.store, before);
    });
  }

  test('a modal leaves out a user Discord does not know', () async {
    final bot = _Bot(respond: (_) => 404);

    await bot.send(
      _modal({
        'user_select': ['999999999999999999'],
      }, dm: true),
    );

    expect(bot.get<Map<String, dynamic>>()['user_select'], isEmpty);
  });

  group('commands with the same name', () {
    late _Bot bot;

    CommandDeclarationBuilder slash(CommandContextType context) =>
        CommandDeclarationBuilder()
          ..setName('report')
          ..setDescription('Report')
          ..setContext(context)
          ..setHandle(
            (CommandContext ctx, CommandOptions options) =>
                bot.received.add(context),
          );

    setUp(() => bot = _Bot());

    test('each kind runs its own handler', () async {
      bot.harness.commands
        ..addCommand(slash(.guild))
        ..addCommand(
          UserCommandBuilder()
            ..setName('report')
            ..setHandle((ctx, options) => bot.received.add('user')),
        )
        ..addCommand(
          MessageCommandBuilder()
            ..setName('report')
            ..setHandle((ctx, options) => bot.received.add('message')),
        );

      for (final payload in [
        _menuCommand(2, _target, _resolved),
        _menuCommand(3, _message, {
          'messages': {_message: _messageJson()},
        }),
        _command(const [], withResolved: false),
      ]) {
        payload['data']['name'] = 'report';
        await bot.send(payload);
      }

      expect(bot.received, ['user', 'message', CommandContextType.guild]);
    });

    test('a global and a guild command run their own handler', () async {
      bot.harness.commands
        ..addCommand(slash(.global))
        ..addCommand(slash(.guild));

      for (final guildId in [_guild, null]) {
        final payload = _command(const [], withResolved: false);
        payload['data']['name'] = 'report';
        payload['data']['guild_id'] = guildId;
        await bot.send(payload);
      }

      expect(bot.received, [
        CommandContextType.guild,
        CommandContextType.global,
      ]);
    });
  });

  test('each sub-command has its own autocomplete function', () async {
    final bot = _Bot();
    Option item(String name) => Option.string(
      name: 'item',
      description: 'The item',
      autocomplete: true,
      onAutocomplete: (ctx) {
        bot.received.add('$name ${ctx.options}');
        return [];
      },
    );
    void Function(SubCommandBuilder) sub(String name, String path) =>
        (command) => command
          ..setName(name)
          ..setDescription(name)
          ..addOption(item(path))
          ..setHandle((ctx, options) {});

    bot.harness.commands.addCommand(
      CommandDeclarationBuilder()
        ..setName('shop')
        ..setDescription('Shop')
        ..addSubCommand(sub('buy', 'buy'))
        ..addSubCommand(sub('sell', 'sell'))
        ..createGroup(
          (group) => group
            ..setName('admin')
            ..setDescription('Admin')
            ..addSubCommand(sub('buy', 'admin.buy')),
        ),
    );

    const typed = [
      {'name': 'count', 'type': 4, 'value': 2},
      {'name': 'item', 'type': 3, 'value': 'a', 'focused': true},
    ];
    const buy = {'name': 'buy', 'type': 1, 'options': typed};
    for (final option in [
      buy,
      {...buy, 'name': 'sell'},
      {
        'name': 'admin',
        'type': 2,
        'options': [buy],
      },
    ]) {
      await bot.send(
        _interaction(.applicationCommandAutocomplete, {
          'id': '771825006014889984',
          'name': 'shop',
          'type': 1,
          'options': [option],
        }),
      );
    }

    expect(bot.received, [
      'buy {count: 2}',
      'sell {count: 2}',
      'admin.buy {count: 2}',
    ]);
  });

  _Json resolvedChannel({String? bot = '2048', String? user = '4'}) => {
    'channels': {
      _otherChannel: {
        'id': _otherChannel,
        'type': 0,
        'name': 'general',
        'permissions': ?user,
        'app_permissions': ?bot,
      },
    },
  };

  _Json commandWith(_Json resolved, {List<_Json>? options}) =>
      _interaction(.applicationCommand, {
        'id': '771825006014889984',
        'name': 'run',
        'type': 1,
        'options': options ?? [_channelOption],
        'resolved': resolved,
      });

  void expectPermissions(Map<Snowflake, ChannelPermissions> permissions) {
    expect(permissions.keys, [Snowflake.parse(_otherChannel)]);
    final ChannelPermissions(:bot, :user) = permissions.values.single;
    expect(bot?.list, [Permission.sendMessages]);
    expect(user?.list, [Permission.banMembers]);
  }

  test('a channel option gives the permissions of the bot and the '
      'user', () async {
    final bot = _Bot(cache: await _seededCache());

    await bot.send(commandWith(resolvedChannel()));

    final channel = bot.get<CommandOptions>().require<Channel>('channel');
    final permissions = bot.get<GuildCommandContext>().channelPermissions;
    expectPermissions(permissions);
    expect(permissions[channel.id]?.bot?.raw, 2048);
    expect(bot.requests, isEmpty);
  });

  test('a channel option of a subcommand gives its permissions', () async {
    final bot = _Bot(cache: await _seededCache());
    bot.harness.commands.commandsHandler.add(
      CommandRegistration(
        name: 'run.sub',
        handler: (GuildCommandContext ctx, CommandOptions options) =>
            bot.received.add(ctx),
        declaredOptions: [],
      ),
    );

    await bot.send(
      commandWith(
        resolvedChannel(),
        options: [
          {
            'name': 'sub',
            'type': 1,
            'options': [_channelOption],
          },
        ],
      ),
    );

    expectPermissions(bot.get<GuildCommandContext>().channelPermissions);
  });

  test('a picked channel that the bot cannot view is read from the list of the '
      'guild', () async {
    final bot = _Bot(
      respond: (request) =>
          _path(request) == 'channels/$_otherChannel' ? 403 : _discord(request),
    );

    await bot.send(_component(.channelSelectMenu, _pickedChannel));

    expect(bot.get<List<GuildChannel>>().single.id.value, _otherChannel);
  });

  test('a picked channel that no longer exists is left out', () async {
    final bot = _Bot(
      respond: (request) =>
          _path(request) == 'channels/$_otherChannel' ? 404 : _discord(request),
    );

    await bot.send(_component(.channelSelectMenu, _pickedChannel));

    expect(bot.get<List<GuildChannel>>(), isEmpty);
  });

  test('a channel select gives the permissions of the bot and the '
      'user', () async {
    final bot = _Bot(cache: await _seededCache());

    await bot.send(
      _component(.channelSelectMenu, {
        'values': [_otherChannel],
        'resolved': resolvedChannel(),
      }),
    );

    expectPermissions(bot.get<GuildSelectContext>().channelPermissions);
  });

  test('a channel select in a modal gives the permissions of the bot and the '
      'user', () async {
    final bot = _Bot(cache: await _seededCache());
    final payload = _modal({
      'channel_select': [_otherChannel],
    });
    (payload['data'] as _Json)['resolved'] = resolvedChannel();

    await bot.send(payload);

    expectPermissions(bot.get<GuildModalContext>().channelPermissions);
  });

  test('permissions that Discord does not send are null', () async {
    final bot = _Bot(cache: await _seededCache());

    await bot.send(commandWith(resolvedChannel(bot: null, user: null)));

    final permissions = bot
        .get<GuildCommandContext>()
        .channelPermissions[Snowflake.parse(_otherChannel)];
    expect(permissions, isNotNull);
    expect(permissions?.bot, isNull);
    expect(permissions?.user, isNull);
  });

  test('an interaction without a picked channel has no channel '
      'permissions', () async {
    final bot = _Bot(cache: await _seededCache());

    await bot.send(_command([], withResolved: false));

    expect(bot.get<GuildCommandContext>().channelPermissions, isEmpty);
  });

  test('an option missing from the resolved data is read from the '
      'cache', () async {
    final bot = _Bot(cache: await _seededCache());

    await bot.send(_command([_memberOption], withResolved: false));

    expect(
      bot.get<CommandOptions>().require<Member>('member').id.value,
      _target,
    );
    expect(bot.requests, isEmpty);
  });

  test('a failed request reaches onCommandError with the original '
      'exception', () async {
    final failure = Exception('member unavailable');
    final bot = _Bot(
      respond: (request) =>
          _path(request) == _targetPath ? failure : _discord(request),
    );
    final failures = <CommandFailure>[];
    bot.harness.commands.onCommandError = failures.add;

    await bot.harness.commands.dispatcher.dispatch(
      _command([_memberOption], withResolved: false),
    );

    expect(bot.received, isEmpty);
    expect(failures.single.commandName, 'run');
    expect(failures.single.error, same(failure));
  });

  for (final (name, payload) in [
    ('slash command', () => _command([])),
    ('user context menu', () => _menuCommand(2, _target, _resolved)),
    (
      'message context menu',
      () => _menuCommand(3, _message, {
        'messages': {_message: _messageJson()},
      }),
    ),
  ]) {
    test('$name: the guild and the channel are requested on demand', () async {
      final bot = _Bot();
      await bot.send(payload());
      final ctx = bot.get<CommandContext>();
      expect(bot.requests, isEmpty);

      expect((await ctx.resolveGuild())?.name, 'Mineral');
      expect((await ctx.resolveChannel<GuildTextChannel>())?.name, 'general');
      expect(bot.requests, containsAll([_guildPath, _channelPath]));
    });
  }

  test('slash command in a DM: there is no guild to read', () async {
    final bot = _Bot();
    await bot.send(_command([], dm: true));
    final ctx = bot.get<GlobalCommandContext>();

    expect(ctx.guildId, isNull);
    expect(await ctx.resolveGuild(), isNull);
    expect(bot.requests, isEmpty);
    expect((await ctx.resolveChannel<PrivateChannel>())?.id.value, _dmChannel);
  });

  test('autocomplete: the guild and the channel are requested on '
      'demand', () async {
    final bot = _Bot();
    await bot.send(_autocomplete());
    final ctx = bot.get<AutocompleteContext>();
    expect(bot.requests, isEmpty);

    expect((await ctx.resolveGuild())?.name, 'Mineral');
    expect((await ctx.resolveChannel<GuildTextChannel>())?.name, 'general');
  });

  test('the hook of a failed command answers the member', () async {
    final bot = _Bot(cache: await _seededCache());
    bot.harness.commands.commandsHandler
      ..clear()
      ..add(
        CommandRegistration(
          name: 'run',
          handler: (CommandContext ctx, CommandOptions options) =>
              throw StateError('broken'),
          declaredOptions: [],
        ),
      );
    bot.harness.commands.onCommandError = (failure) async {
      await failure.interaction?.reply(
        builder: MessageBuilder.text('Something went wrong.'),
      );
    };

    await bot.send(_command([]));

    expect(bot.harness.http.calls, [
      (
        method: 'POST',
        path: '/interactions/786008729715212338/interaction-token/callback',
      ),
    ]);
  });

  test('an error of the hook is logged and does not escape', () async {
    final bot = _Bot(
      respond: (request) => _path(request) == _targetPath
          ? Exception('member unavailable')
          : _discord(request),
    );
    bot.harness.commands.onCommandError = (failure) async =>
        throw StateError('refused answer');

    await bot.harness.commands.dispatcher.dispatch(
      _command([_memberOption], withResolved: false),
    );

    expect(
      bot.harness.logger.errors,
      contains(contains('onCommandError failed for "run"')),
    );
  });

  test(
    'a failed autocomplete reaches onCommandError with its option',
    () async {
      final bot = _Bot(cache: await _seededCache());
      final failures = <CommandFailure>[];
      bot.harness.commands
        ..onCommandError = failures.add
        ..addCommand(
          CommandDeclarationBuilder()
            ..setName('broken')
            ..setDescription('Fails to suggest')
            ..addOption(
              Option.string(
                name: 'query',
                description: 'The query',
                autocomplete: true,
                onAutocomplete: (ctx) => throw StateError('no index'),
              ),
            )
            ..setHandle((GuildCommandContext ctx, CommandOptions options) {}),
        );
      final payload = _autocomplete();
      (payload['data'] as _Json)['name'] = 'broken';

      await bot.send(payload);

      final failure = failures.single;
      expect(failure.commandName, 'broken');
      expect(failure.optionName, 'query');
      expect(failure.error, isA<StateError>());
      expect(failure.interaction, isNull);
    },
  );
}
