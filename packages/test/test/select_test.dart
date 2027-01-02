import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:mineral_test/src/simulators/interaction_payloads.dart';
import 'package:test/test.dart';

final class _Text extends GuildTextSelectEvent {
  List<String>? values;
  String? invoker;

  @override
  String? get customId => 'ticket:category';

  @override
  Future<void> handle(GuildSelectContext ctx, List<String> values) async {
    this.values = values;
    invoker = ctx.member.id.value;
  }
}

final class _PrivateText extends PrivateTextSelectEvent {
  List<String>? values;

  @override
  String? get customId => 'ticket:category';

  @override
  Future<void> handle(PrivateSelectContext ctx, List<String> values) async {
    this.values = values;
  }
}

final class _Members extends GuildMemberSelectEvent {
  List<String> ids = const [];

  @override
  String? get customId => 'pick:user';

  @override
  Future<void> handle(GuildSelectContext ctx, List<Member> members) async {
    ids = members.map((m) => m.id.value).toList();
  }
}

final class _Roles extends GuildRoleSelectEvent {
  List<String> ids = const [];

  @override
  String? get customId => 'pick:role';

  @override
  Future<void> handle(GuildSelectContext ctx, List<Role> roles) async {
    ids = roles.map((r) => r.id.value).toList();
  }
}

final class _Channels extends GuildChannelSelectEvent {
  List<String> ids = const [];

  @override
  String? get customId => 'pick:channel';

  @override
  Future<void> handle(
    GuildSelectContext ctx,
    List<GuildChannel> channels,
  ) async {
    ids = channels.map((c) => c.id.value).toList();
  }
}

void main() {
  late TestBot bot;
  late TestUser user;
  late TestGuild guild;

  setUp(() async {
    bot = await TestBot.create();
    user = TestUserBuilder().build();
    guild = TestGuildBuilder().build();
  });

  tearDown(() => bot.dispose());

  group('simulateSelect', () {
    test('a text menu hands over the chosen strings', () async {
      final handler = _Text();
      bot.client.register<_Text>(() => handler);

      await bot.simulateSelect(
        'ticket:category',
        selectedBy: user,
        values: ['billing', 'bug'],
        in_: guild,
      );

      expect(handler.values, ['billing', 'bug']);
      expect(handler.invoker, user.id);
      expect(bot.errors, isEmpty);
    });

    test('a text menu works in a DM', () async {
      final handler = _PrivateText();
      bot.client.register<_PrivateText>(() => handler);

      await bot.simulateSelect(
        'ticket:category',
        selectedBy: user,
        values: ['billing'],
      );

      expect(handler.values, ['billing']);
    });

    test('a user menu resolves the chosen members', () async {
      final target = TestMemberBuilder().ofGuild(guild).build();
      bot.dataStore.seed(guilds: [guild], members: [target]);
      final handler = _Members();
      bot.client.register<_Members>(() => handler);

      await bot.simulateSelect(
        'pick:user',
        selectedBy: user,
        values: [target.user],
        in_: guild,
      );

      expect(handler.ids, [target.id]);
    });

    test('a role menu resolves the chosen roles', () async {
      final role = TestRoleBuilder().ofGuild(guild).build();
      final handler = _Roles();
      bot.client.register<_Roles>(() => handler);

      await bot.simulateSelect(
        'pick:role',
        selectedBy: user,
        values: [role],
        in_: guild,
      );

      expect(handler.ids, [role.id]);
    });

    test('a channel menu resolves the chosen channels', () async {
      final channel = TestChannelBuilder().ofGuild(guild).build();
      final handler = _Channels();
      bot.client.register<_Channels>(() => handler);

      await bot.simulateSelect(
        'pick:channel',
        selectedBy: user,
        values: [channel],
        in_: guild,
      );

      expect(handler.ids, [channel.id]);
    });

    test('a select nobody handles is a StateError', () async {
      await expectLater(
        bot.simulateSelect(
          'nobody',
          selectedBy: user,
          values: ['a'],
          in_: guild,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('"nobody"'),
          ),
        ),
      );
    });

    test('an empty list is an ArgumentError', () async {
      await expectLater(
        bot.simulateSelect('x', selectedBy: user, values: const []),
        throwsArgumentError,
      );
    });

    test('mixed values are an ArgumentError', () async {
      final role = TestRoleBuilder().ofGuild(guild).build();

      await expectLater(
        bot.simulateSelect('x', selectedBy: user, values: ['a', role]),
        throwsArgumentError,
      );
    });

    test('an unsupported value is an ArgumentError', () async {
      await expectLater(
        bot.simulateSelect('x', selectedBy: user, values: [1]),
        throwsArgumentError,
      );
    });

    test('whenSelect dispatches the same way', () async {
      final handler = _Text();
      bot.client.register<_Text>(() => handler);

      await bot
          .whenSelect('ticket:category')
          .withValues(['bug'])
          .selectedBy(user)
          .in_(guild)
          .dispatch();

      expect(handler.values, ['bug']);
    });
  });

  group('select payload', () {
    final payloads = InteractionPayloads(SimulationIds());
    final user = TestUserBuilder().build();
    final guild = TestGuildBuilder().build();
    final channel = TestChannelBuilder().ofGuild(guild).build();

    Map<String, dynamic> data(List<Object> values) =>
        payloads.select(
              customId: 'menu',
              values: values,
              user: user,
              channel: channel,
              memberOf: (_) => null,
            )['data']
            as Map<String, dynamic>;

    test('component type follows the values', () {
      final role = TestRoleBuilder().ofGuild(guild).build();

      expect(data(['a'])['component_type'], 3);
      expect(data([user])['component_type'], 5);
      expect(
        data([TestMemberBuilder().ofGuild(guild).build()])['component_type'],
        5,
      );
      expect(data([role])['component_type'], 6);
      expect(data([channel])['component_type'], 8);
    });

    test('values are the ids and resolved holds the entities', () {
      final role = TestRoleBuilder().ofGuild(guild).build();

      expect(data(['a', 'b'])['values'], ['a', 'b']);
      expect(data([role])['values'], [role.id]);
      expect(((data([role])['resolved'] as Map)['roles'] as Map).keys, [
        role.id,
      ]);
    });
  });
}
