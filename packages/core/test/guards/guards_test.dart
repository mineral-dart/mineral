import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/interaction_part.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_entity_context.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/mocks.dart';
import '../helpers/raw_payloads.dart';

Map<String, dynamic> _payload({
  String user = '3',
  String? guild = '20',
  String channel = '12',
  String permissions = '0',
  List<String> roles = const [],
  List<Map<String, dynamic>> entitlements = const [],
  Map<String, dynamic> data = const {},
}) => {
  'id': '10',
  'application_id': '11',
  'token': 'tok',
  'version': 1,
  'channel_id': channel,
  'guild_id': ?guild,
  if (guild == null)
    'user': rawUser(user)
  else
    'member': {
      'user': rawUser(user),
      'permissions': permissions,
      'roles': roles,
    },
  'message': {'id': '13', 'channel_id': channel},
  'data': data,
  'entitlements': entitlements,
};

GuardedInteraction _interaction([Map<String, dynamic>? payload]) =>
    GuardedInteraction('daily', InteractionDetails(payload ?? _payload()));

DataStoreContract _dataStore(HttpClientContract http) {
  final fake = FakeDataStore(http);
  final dataStore = MockDataStore();
  when(
    () => dataStore.interaction,
  ).thenReturn(InteractionPart(FakeMarshaller(), fake));
  return dataStore;
}

final class _Named implements Guard {
  final String name;
  final bool allows;
  final List<String> calls;

  _Named(this.name, this.calls, {this.allows = true});

  @override
  MessageBuilder? check(GuardedInteraction interaction) {
    calls.add('$name ${interaction.name}');
    return allows ? null : MessageBuilder.text('refused by $name');
  }
}

final class _Button implements InteractiveButton, Guarded {
  int guardReads = 0;
  int runs = 0;
  final List<Guard> _guards;

  _Button(this._guards);

  @override
  String get customId => 'claim:{day}';

  @override
  List<Guard> get guards {
    guardReads++;
    return _guards;
  }

  @override
  Button build() => Button.primary('claim:1', label: 'Claim');

  @override
  void handle(ButtonContext ctx) => runs++;
}

void main() {
  group('Cooldown', () {
    test('refuses the same user until the end of the duration', () async {
      final cooldown = Cooldown(const Duration(milliseconds: 20));

      expect(cooldown.check(_interaction()), isNull);
      expect(cooldown.check(_interaction()), isNotNull);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(cooldown.check(_interaction()), isNull);
    });

    test('does not start, nor refuse, while an option is filled', () {
      final cooldown = Cooldown(const Duration(hours: 1));
      final typing = GuardedInteraction(
        'daily',
        InteractionDetails(_payload()),
        isAutocomplete: true,
      );

      expect(cooldown.check(typing), isNull);
      expect(cooldown.check(_interaction()), isNull);
      expect(cooldown.check(typing), isNull);
    });

    test('is separate for each user by default', () {
      final cooldown = Cooldown(const Duration(hours: 1));

      expect(cooldown.check(_interaction()), isNull);
      expect(cooldown.check(_interaction(_payload(user: '4'))), isNull);
    });

    test('can be shared by a channel or a guild', () {
      final perChannel = Cooldown(
        const Duration(hours: 1),
        per: CooldownScope.channel,
      );
      final perGuild = Cooldown(
        const Duration(hours: 1),
        per: CooldownScope.guild,
      );
      final other = _payload(user: '4', channel: '99');

      expect(perChannel.check(_interaction()), isNull);
      expect(perChannel.check(_interaction(_payload(user: '4'))), isNotNull);
      expect(perChannel.check(_interaction(other)), isNull);
      expect(perGuild.check(_interaction()), isNull);
      expect(perGuild.check(_interaction(other)), isNotNull);
    });

    test('gives the end of the cooldown to the refusal', () {
      final before = DateTime.now();
      DateTime? end;
      final cooldown = Cooldown(
        const Duration(hours: 1),
        refusal: (_, availableAt) {
          end = availableAt;
          return MessageBuilder.text('later');
        },
      )..check(_interaction());

      expect(cooldown.check(_interaction()), isNotNull);
      expect(end!.difference(before).inMinutes, 60);
    });
  });

  group('RequirePermissions', () {
    final guard = RequirePermissions([
      Permission.banMembers,
      Permission.kickMembers,
    ]);

    test('needs every permission', () {
      expect(guard.check(_interaction(_payload(permissions: '6'))), isNull);
      expect(guard.check(_interaction(_payload(permissions: '4'))), isNotNull);
    });

    test('lets the administrators through', () {
      expect(guard.check(_interaction(_payload(permissions: '8'))), isNull);
    });

    test('refuses in a direct message', () {
      expect(guard.check(_interaction(_payload(guild: null))), isNotNull);
    });
  });

  test('RequirePremium shows the purchase button without the SKU', () {
    final guard = RequirePremium(Snowflake('500'));
    final entitlement = {
      'id': '1',
      'sku_id': '500',
      'application_id': '2',
      'user_id': '3',
      'type': 8,
      'deleted': false,
    };

    expect(
      guard.check(_interaction(_payload(entitlements: [entitlement]))),
      isNull,
    );
    expect(
      '${(guard.check(_interaction()) as MessageBuilder).build()}',
      contains('sku_id: 500'),
    );
  });

  test('the interaction gives the place and the roles of the user', () {
    final inGuild = _interaction(_payload(roles: ['7', '8']));
    final direct = _interaction(_payload(guild: null));

    expect(inGuild.userId, Snowflake('3'));
    expect(inGuild.guildId, Snowflake('20'));
    expect(inGuild.channelId, Snowflake('12'));
    expect(inGuild.roleIds, [Snowflake('7'), Snowflake('8')]);
    expect(direct.userId, Snowflake('3'));
    expect(direct.guildId, isNull);
    expect(direct.permissions, isNull);
    expect(direct.roleIds, isEmpty);
  });

  group('commands', () {
    late FakeHttpClient http;
    late FakeLogger logger;
    late List<String> calls;
    late int runs;

    Future<void> run(CommandBuilder command, Map<String, dynamic> data) async {
      http = FakeHttpClient();
      logger = FakeLogger();
      final dataStore = _dataStore(http);
      final manager = CommandInteractionManager(
        marshaller: FakeMarshaller(logger: logger, dataStore: dataStore),
        dataStore: dataStore,
        ctx: fakeEntityContext(dataStore: dataStore),
      )..addCommand(command);
      await manager.dispatcher.dispatch(_payload(guild: null, data: data));
    }

    setUp(() {
      calls = [];
      runs = 0;
    });

    test('a refusal answers the user and skips the handler', () async {
      await run(
        CommandDeclarationBuilder()
          ..setName('daily')
          ..setDescription('Test')
          ..addGuard(_Named('first', calls))
          ..addGuard(_Named('second', calls, allows: false))
          ..addGuard(_Named('third', calls))
          ..setHandle((ctx, options) => runs++),
        {'name': 'daily'},
      );

      expect(logger.errors, isEmpty);
      expect(calls, ['first daily', 'second daily']);
      expect(runs, 0);
      expect(http.calls.single.path, endsWith('/interactions/10/tok/callback'));
      final body = http.requests.single.body as Map<String, dynamic>;
      expect('$body', contains('refused by second'));
      expect(((body['data'] as Map)['flags'] as int) & 64, 64);
    });

    test(
      'the guards of a command run before those of its sub-command',
      () async {
        await run(
          CommandDeclarationBuilder()
            ..setName('shop')
            ..setDescription('Test')
            ..addGuard(_Named('command', calls))
            ..createGroup(
              (group) => group
                ..setName('admin')
                ..setDescription('Test')
                ..addGuard(_Named('group', calls))
                ..addSubCommand(
                  (sub) => sub
                    ..setName('add')
                    ..setDescription('Test')
                    ..addGuard(_Named('sub', calls, allows: false))
                    ..setHandle((ctx, options) => runs++),
                ),
            ),
          {
            'name': 'shop',
            'options': [
              {
                'name': 'admin',
                'type': 2,
                'options': [
                  {'name': 'add', 'type': 1, 'options': <dynamic>[]},
                ],
              },
            ],
          },
        );

        expect(calls, [
          'command shop.admin.add',
          'group shop.admin.add',
          'sub shop.admin.add',
        ]);
        expect(runs, 0);
      },
    );

    test('context menu commands are guarded', () async {
      await run(
        UserCommandBuilder()
          ..setName('Report')
          ..addGuard(_Named('guard', calls, allows: false))
          ..setHandle((ctx, options) => runs++),
        {'name': 'Report', 'type': 2, 'target_id': '4'},
      );

      expect(logger.errors, isEmpty);
      expect(calls, ['guard Report']);
      expect(runs, 0);
    });
  });

  group('components', () {
    late FakeHttpClient http;
    late InteractiveComponentManager manager;

    ButtonContext click() => PrivateButtonContext(
      ctx: fakeEntityContext(dataStore: _dataStore(http)),
      id: Snowflake('10'),
      applicationId: Snowflake('11'),
      token: 'tok',
      version: 1,
      customId: 'claim:2',
      authorId: Snowflake('3'),
      channelId: Snowflake('12'),
      messageId: Snowflake('13'),
      details: InteractionDetails(_payload(guild: null)),
    );

    setUp(() {
      http = FakeHttpClient();
      manager = InteractiveComponentManager(logger: FakeLogger());
    });

    test('a refusal answers the user and skips the handler', () async {
      final calls = <String>[];
      final button = _Button([_Named('guard', calls, allows: false)]);
      manager.register(button);

      await manager.dispatch('claim:2', [click()]);

      expect(calls, ['guard claim:2']);
      expect(button.runs, 0);
      expect(http.calls.single.path, endsWith('/interactions/10/tok/callback'));
    });

    test('a cooldown keeps its state from one click to the next', () async {
      final button = _Button([Cooldown(const Duration(hours: 1))]);
      manager.register(button);

      await manager.dispatch('claim:2', [click()]);
      await manager.dispatch('claim:2', [click()]);

      expect(button.runs, 1);
      expect(button.guardReads, 1);
    });
  });
}
