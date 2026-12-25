import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart' hide MemberBuilder;
import 'package:test/test.dart';

final class _Edit implements CommandDeclaration {
  final Future<void> Function(Member member) _act;

  _Edit(this._act);

  Future<void> handle(GuildCommandContext ctx, CommandOptions options) async {
    await _act(options.require<Member>('target'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('edit')
      ..setDescription('Edits a member')
      ..addOption(
        Option.user(name: 'target', description: 'Who', required: true),
      )
      ..setHandle(handle);
  }
}

void main() {
  late TestBot bot;
  final guild = TestGuildBuilder().build();
  final role = TestRoleBuilder().ofGuild(guild).build();
  final target = TestMemberBuilder()
      .ofGuild(guild)
      .withRole(role)
      .withNickname('Ally')
      .build();

  setUp(() async {
    bot = await TestBot.create();
    bot.dataStore.seed(guilds: [guild], roles: [role], members: [target]);
  });

  tearDown(() => bot.dispose());

  Future<TestMember> after(Future<void> Function(Member member) act) async {
    bot.client.register<_Edit>(() => _Edit(act));
    await bot.simulateCommand(
      'edit',
      invokedBy: TestUserBuilder().build(),
      options: {'target': target},
      in_: guild,
    );
    expect(bot.errors, isEmpty);
    return bot.dataStore.member(target.id, in_: guild);
  }

  test('exclude excludes the seeded member', () async {
    final member = await after(
      (m) => m.exclude(duration: const Duration(hours: 1), reason: 'spam'),
    );

    expect(member.isExcluded, isTrue);
    expect(
      member.excludedUntil!.difference(DateTime.now()).inMinutes,
      inInclusiveRange(58, 60),
    );
    expect(member.nickname, 'Ally');
    expect(member.roles, [role]);

    final edit = bot.actions.memberEdits.single;
    expect(edit.memberId, target.id);
    expect(edit.reason, 'spam');
  });

  test('unExclude ends the exclusion', () async {
    final member = await after((m) async {
      await m.exclude();
      await m.unExclude();
    });

    expect(member.isExcluded, isFalse);
  });

  test('the bot reads the edited member back', () async {
    late Member read;
    await after((m) async {
      await m.exclude();
      read = (await (await m.resolveServer()).members.get(
        m.id.value,
        force: true,
      ))!;
    });

    expect(read.isExcluded, isTrue);
  });

  test('a role change keeps the exclusion', () async {
    final member = await after((m) async {
      await m.exclude();
      await m.roles.remove(role.id);
    });

    expect(member.roles, isEmpty);
    expect(member.isExcluded, isTrue);
  });

  test('edit changes the nickname, mute and deafen states', () async {
    final member = await after(
      (m) => m.edit(
        MemberBuilder(nickname: 'Bob', isMuted: true, isDeafened: true),
      ),
    );

    expect(member.nickname, 'Bob');
    expect(member.isMuted, isTrue);
    expect(member.isDeafened, isTrue);
  });

  test('flags are updated', () async {
    final member = await after((m) => m.flags.allowBypassVerification());

    expect(member.flags, MemberFlag.bypassedVerification.value);
  });

  test('editing an unknown member fails like Discord', () async {
    bot.client.register<_Edit>(
      () => _Edit((m) async {
        await m.ban();
        await m.exclude();
      }),
    );

    await bot.simulateCommand(
      'edit',
      invokedBy: TestUserBuilder().build(),
      options: {'target': target},
      in_: guild,
    );

    expect('${bot.errors.single.error}', contains('Unknown Member'));
    expect(bot.actions.memberEdits, isEmpty);
  });
}
