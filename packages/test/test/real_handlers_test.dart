import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _Ping implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('pong'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('ping')
      ..setDescription('Replies pong')
      ..setHandle(handle);
  }
}

final class _Echo implements CommandDeclaration {
  String? invokerId;
  String? guildName;

  Future<void> handle(GuildCommandContext ctx, CommandOptions options) async {
    invokerId = ctx.member.id.value;
    guildName = ctx.guild.name;
    await ctx.interaction.reply(
      builder: MessageBuilder.text(options.require<String>('message')),
    );
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('echo')
      ..setDescription('Echoes a message')
      ..addOption(
        Option.string(
          name: 'message',
          description: 'What to echo',
          required: true,
        ),
      )
      ..setHandle(handle);
  }
}

final class _Mod implements CommandDeclaration {
  String? reason;

  Future<void> warn(GuildCommandContext ctx, CommandOptions options) async {
    reason = options.require<String>('reason');
    await ctx.interaction.reply(
      builder: MessageBuilder.text('warned: $reason'),
      ephemeral: true,
    );
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('mod')
      ..setDescription('Moderation')
      ..addSubCommand(
        (sub) => sub
          ..setName('warn')
          ..setDescription('Warn someone')
          ..addOption(
            Option.string(name: 'reason', description: 'Why', required: true),
          )
          ..setHandle(warn),
      );
  }
}

final class _Boom implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    throw StateError('command exploded');
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('boom')
      ..setDescription('Always fails')
      ..setHandle(handle);
  }
}

final class _Slow implements CommandDeclaration {
  Future<void> handle(GlobalCommandContext ctx, CommandOptions options) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await ctx.interaction.reply(builder: MessageBuilder.text('slow done'));
  }

  @override
  CommandDeclarationBuilder build() {
    return CommandDeclarationBuilder()
      ..setName('slow')
      ..setDescription('Replies late')
      ..setHandle(handle);
  }
}

final class _Welcome extends GuildMemberAddEvent {
  final String roleId;
  String? username;
  String? guildName;

  _Welcome(this.roleId);

  @override
  Future<void> handle(Member member, Guild guild) async {
    username = member.username;
    guildName = guild.name;
    await member.roles.add(roleId);
  }
}

final class _ExplodingWelcome extends GuildMemberAddEvent {
  @override
  Future<void> handle(Member member, Guild guild) async {
    throw StateError('welcome exploded');
  }
}

final class _RecordingWelcome extends GuildMemberAddEvent {
  final List<String> seen = [];

  @override
  Future<void> handle(Member member, Guild guild) async {
    seen.add('${member.username}@${guild.name}');
  }
}

final class _OpenFeedback extends GuildButtonClickEvent {
  @override
  String? get customId => 'open_feedback';

  @override
  Future<void> handle(GuildButtonContext ctx) async {
    final modal = ModalBuilder('submit_feedback')
      ..setTitle('Share your feedback')
      ..addTextInput(
        customId: 'subject',
        label: 'Subject',
        placeholder: 'Brief summary',
        isRequired: true,
      );

    await ctx.interaction.modal(modal);
  }
}

final class _SubmitFeedback extends GuildModalSubmitEvent<Map<String, String>> {
  @override
  String? get customId => 'submit_feedback';

  @override
  Future<void> handle(GuildModalContext ctx, Map<String, String> data) async {
    await ctx.interaction.reply(
      builder: MessageBuilder.text('thanks for ${data['subject']}'),
      ephemeral: true,
    );
  }
}

final class _AckButton implements InteractiveButton {
  @override
  String get customId => 'ack';

  @override
  Button build() => Button.primary('ack', label: 'Ack');

  @override
  Future<void> handle(ButtonContext ctx) async {
    await ctx.interaction.reply(builder: MessageBuilder.text('acked'));
  }
}

final _closeTicket = CustomIdPattern('ticket:close:{ticketId}');

final class _CloseTicketEvent extends GuildButtonClickEvent {
  @override
  String? get customId => _closeTicket.pattern;

  @override
  Future<void> handle(GuildButtonContext ctx) async {
    final ticketId = _closeTicket
        .parse(ctx.customId)
        .require<Snowflake>('ticketId');
    await ctx.interaction.reply(
      builder: MessageBuilder.text('event $ticketId'),
    );
  }
}

final class _CloseTicketButton implements InteractiveButton {
  @override
  String get customId => _closeTicket.pattern;

  @override
  Button build() => throw UnimplementedError();

  @override
  Future<void> handle(ButtonContext ctx) async {
    final ticketId = _closeTicket.parse(ctx.customId).require<int>('ticketId');
    await ctx.interaction.reply(
      builder: MessageBuilder.text('component $ticketId'),
    );
  }
}

final class _RenameTicket extends GuildModalSubmitEvent<Map<String, String>> {
  @override
  String? get customId => 'ticket:rename:{ticketId}';

  @override
  Future<void> handle(GuildModalContext ctx, Map<String, String> data) async {
    await ctx.interaction.reply(builder: MessageBuilder.text(ctx.customId));
  }
}

final class _BrokenButton implements InteractiveButton {
  @override
  String get customId => 'broken';

  @override
  Button build() => Button.primary('broken', label: 'Broken');

  @override
  Future<void> handle(ButtonContext ctx) async {
    throw StateError('button exploded');
  }
}

final class _LightPing extends OnCommandListener {
  @override
  String get command => 'light';

  @override
  Future<void> handle(CommandInvocation invocation) async {
    await TestInteractionResponder.reply(
      interactionId: invocation.interactionId,
      token: invocation.token,
      content: 'light pong',
    );
  }
}

final class _LightBoom extends OnCommandListener {
  @override
  String get command => 'light_boom';

  @override
  Future<void> handle(CommandInvocation invocation) async {
    throw StateError('light exploded');
  }
}

final class _LightJoin extends OnMemberJoinListener {
  final List<String> seen = [];

  @override
  Future<void> handle(TestMember member, TestGuild guild) async {
    seen.add('${member.user.username}@${guild.name}');
  }
}

final class _LightJoinBoom extends OnMemberJoinListener {
  @override
  Future<void> handle(TestMember member, TestGuild guild) async {
    throw StateError('light join exploded');
  }
}

Map<String, dynamic> _rawJoin({
  required String guildId,
  required String userId,
  required String username,
}) => {
  'guild_id': guildId,
  'user': {
    'id': userId,
    'username': username,
    'discriminator': '0',
    'global_name': username,
    'avatar': null,
    'bot': false,
  },
  'nick': null,
  'roles': <String>[],
  'joined_at': '2026-01-01T00:00:00.000000+00:00',
  'premium_since': null,
  'deaf': false,
  'mute': false,
  'flags': 0,
  'pending': false,
};

void main() {
  late TestBot bot;
  late TestUser user;
  late TestGuild guild;

  setUp(() async {
    bot = await TestBot.create();
    user = TestUserBuilder().withUsername('alice').build();
    guild = TestGuildBuilder().withName('Mineral HQ').ownedBy(user).build();
  });

  tearDown(() => bot.dispose());

  test('1. global slash command reaches its real handler', () async {
    bot.client.register<_Ping>(_Ping.new);

    await bot.simulateCommand('ping', invokedBy: user);

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'pong')),
    );
    expect(bot.errors, isEmpty);
  });

  test('2. guild command receives option, member and guild', () async {
    final echo = _Echo();
    bot.client.register<_Echo>(() => echo);

    await bot.simulateCommand(
      'echo',
      options: {'message': 'hi'},
      invokedBy: user,
      in_: guild,
    );

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'hi')),
    );
    expect(echo.invokerId, user.id);
    expect(echo.guildName, 'Mineral HQ');
    expect(bot.errors, isEmpty);
  });

  test('3. sub-command path reaches its handler with its option', () async {
    final mod = _Mod();
    bot.client.register<_Mod>(() => mod);

    await bot.simulateCommand(
      'mod.warn',
      options: {'reason': 'spam'},
      invokedBy: user,
      in_: guild,
    );

    expect(mod.reason, 'spam');
    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'warned: spam', ephemeral: true)),
    );
  });

  test('4. a throwing command is reported in bot.errors', () async {
    bot.client.register<_Boom>(_Boom.new);

    await bot.simulateCommand('boom', invokedBy: user);

    final error = bot.errors.single;
    expect(error.commandName, 'boom');
    expect(error.error, isA<StateError>());
    expect(bot.actions.interactionReplies, isEmpty);
  });

  test('5. member join event receives real Member and Guild', () async {
    final role = TestRoleBuilder().ofGuild(guild).withName('newcomer').build();
    final welcome = _Welcome(role.id);
    bot.dataStore.seed(roles: [role]);
    bot.client.register<_Welcome>(() => welcome);
    final joiner = TestUserBuilder().withUsername('bob').build();
    final member = TestMemberBuilder().ofGuild(guild).withUser(joiner).build();

    await bot.simulateMemberJoin(member: member, guild: guild);

    expect(welcome.username, 'bob');
    expect(welcome.guildName, 'Mineral HQ');
    expect(
      bot.actions.roleAssignments,
      contains(isRoleAssigned(memberId: joiner.id, roleId: role.id)),
    );
    expect(bot.errors, isEmpty);
  });

  test('6. member join through the events bucket fires', () async {
    final seen = <String>[];
    bot.client.events.guild.memberAdd((member, guild) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      seen.add('${member.username}@${guild.name}');
    });
    final joiner = TestUserBuilder().withUsername('carol').build();
    final member = TestMemberBuilder().ofGuild(guild).withUser(joiner).build();

    await bot.simulateMemberJoin(member: member, guild: guild);

    expect(seen, ['carol@Mineral HQ']);
    expect(bot.errors, isEmpty);
  });

  test('7. button click event opens a modal only for its custom id', () async {
    bot.client.register<_OpenFeedback>(_OpenFeedback.new);

    await expectLater(
      bot.simulateButton('another', clickedBy: user, in_: guild),
      throwsStateError,
    );
    expect(bot.actions.modals, isEmpty);

    await bot.simulateButton('open_feedback', clickedBy: user, in_: guild);
    expect(
      bot.actions.modals,
      contains(isModalShown(customId: 'submit_feedback')),
    );
    expect(bot.errors, isEmpty);
  });

  test('8. modal submit event replies with a submitted field', () async {
    bot.client.register<_SubmitFeedback>(_SubmitFeedback.new);

    await bot.simulateModalSubmit(
      'submit_feedback',
      fields: {'subject': 'dark mode'},
      submittedBy: user,
      in_: guild,
    );

    expect(
      bot.actions.interactionReplies,
      contains(
        isInteractionReplied(content: 'thanks for dark mode', ephemeral: true),
      ),
    );
    expect(bot.errors, isEmpty);
  });

  test('9. interactive button component runs on simulateButton', () async {
    bot.client.register<_AckButton>(_AckButton.new);

    await bot.simulateButton('ack', clickedBy: user, in_: guild);

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'acked')),
    );
  });

  group('9b. a custom id pattern', () {
    test('reaches a button event', () async {
      bot.client.register<_CloseTicketEvent>(_CloseTicketEvent.new);

      await bot.simulateButton('ticket:close:42', clickedBy: user, in_: guild);

      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'event 42')),
      );
      await expectLater(
        bot.simulateButton('ticket:open:42', clickedBy: user, in_: guild),
        throwsStateError,
      );
    });

    test('reaches a button component', () async {
      bot.client.register<_CloseTicketButton>(_CloseTicketButton.new);

      await bot.simulateButton('ticket:close:42', clickedBy: user, in_: guild);

      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'component 42')),
      );
    });

    test('reaches a modal event', () async {
      bot.client.register<_RenameTicket>(_RenameTicket.new);

      await bot.simulateModalSubmit(
        'ticket:rename:42',
        fields: {'name': 'New name'},
        submittedBy: user,
        in_: guild,
      );

      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'ticket:rename:42')),
      );
    });
  });

  test('10. a handler awaiting a real timer is finished on return', () async {
    bot.client.register<_Slow>(_Slow.new);

    await bot.simulateCommand('slow', invokedBy: user);

    expect(
      bot.actions.interactionReplies,
      contains(isInteractionReplied(content: 'slow done')),
    );
  });

  test('11. simulateGateway reaches the event class', () async {
    final seen = _RecordingWelcome();
    bot.client.register<_RecordingWelcome>(() => seen);
    bot.dataStore.seed(guilds: [guild]);

    await bot.simulateGateway(
      'GUILD_MEMBER_ADD',
      _rawJoin(
        guildId: guild.id,
        userId: '1200000000000000001',
        username: 'dave',
      ),
    );

    expect(seen.seen, ['dave@Mineral HQ']);
  });

  group('12. handler failures', () {
    test('a throwing event is reported with its event name', () async {
      bot.client.register<_ExplodingWelcome>(_ExplodingWelcome.new);
      final member = TestMemberBuilder().ofGuild(guild).build();

      await bot.simulateMemberJoin(member: member, guild: guild);

      final error = bot.errors.single;
      expect(error.eventName, 'guildMemberAdd');
      expect(error.error, isA<StateError>());
    });

    test('a throwing component is reported with its custom id', () async {
      bot.client.register<_BrokenButton>(_BrokenButton.new);

      await bot.simulateButton('broken', clickedBy: user, in_: guild);

      final error = bot.errors.single;
      expect(error.customId, 'broken');
      expect(error.error, isA<StateError>());
    });
  });

  test('13. a failing packet listener throws StateError', () async {
    bot.client.register<_RecordingWelcome>(_RecordingWelcome.new);

    await expectLater(
      bot.simulateGateway(
        'GUILD_MEMBER_ADD',
        _rawJoin(
          guildId: '1300000000000000001',
          userId: '1200000000000000001',
          username: 'ghost',
        ),
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('PacketDispatcher: error in listener for GUILD_MEMBER_ADD'),
        ),
      ),
    );
  });

  test('a packet whose event has no handler is skipped', () async {
    await bot.simulateGateway(
      'GUILD_MEMBER_ADD',
      _rawJoin(
        guildId: '1300000000000000001',
        userId: '1200000000000000001',
        username: 'ghost',
      ),
    );

    expect(bot.errors, isEmpty);
  });

  group('14. lightweight listeners', () {
    test('command and member join listeners are invoked', () async {
      final join = _LightJoin();
      bot.events
        ..register(_LightPing())
        ..register(join);
      final joiner = TestUserBuilder().withUsername('erin').build();
      final member = TestMemberBuilder()
          .ofGuild(guild)
          .withUser(joiner)
          .build();

      await bot.simulateCommand('light', invokedBy: user);
      await bot.simulateMemberJoin(member: member, guild: guild);

      expect(
        bot.actions.interactionReplies,
        contains(isInteractionReplied(content: 'light pong')),
      );
      expect(join.seen, ['erin@Mineral HQ']);
      expect(bot.errors, isEmpty);
    });

    test('throwing listeners land in bot.errors', () async {
      bot.events
        ..register(_LightBoom())
        ..register(_LightJoinBoom());
      final member = TestMemberBuilder().ofGuild(guild).build();

      await bot.simulateCommand('light_boom', invokedBy: user);
      await bot.simulateMemberJoin(member: member, guild: guild);

      expect(bot.errors.map((e) => e.commandName), contains('light_boom'));
      expect(bot.errors.map((e) => e.eventName), contains('guildMemberAdd'));
    });
  });

  test('15. dispose restores the container and a second bot works', () async {
    final outer = IocContainer();
    final restoreOuter = scopedIoc(outer);
    addTearDown(restoreOuter);

    final first = await TestBot.create();
    await first.dispose();
    expect(ioc, same(outer));

    final second = await TestBot.create();
    addTearDown(second.dispose);
    second.client.register<_Ping>(_Ping.new);
    await second.simulateCommand('ping', invokedBy: user);

    expect(
      second.actions.interactionReplies,
      contains(isInteractionReplied(content: 'pong')),
    );
    expect(ioc.resolve<LoggerContract>(), same(second.logger));
  });
}
