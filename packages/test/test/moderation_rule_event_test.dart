import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

void main() {
  late TestBot bot;
  late TestGuild guild;
  late TestUser user;
  late List<RuleExecution> executions;

  setUp(() async {
    bot = await TestBot.create();
    guild = TestGuildBuilder().build();
    user = TestUserBuilder().build();
    bot.dataStore.seed(
      guilds: [guild],
      users: [user],
      members: [TestMemberBuilder().ofGuild(guild).withUser(user).build()],
    );
    executions = [];
    bot.client.events.guild.ruleExecution(executions.add);
  });

  tearDown(() => bot.dispose());

  Future<RuleExecution> execute(
    Map<String, dynamic> action, {
    String? channelId = '1100000000000000003',
  }) async {
    await bot.simulateGateway('AUTO_MODERATION_ACTION_EXECUTION', {
      'guild_id': guild.id,
      'action': action,
      'rule_id': '1100000000000000001',
      'rule_trigger_type': 1,
      'user_id': user.id,
      'channel_id': ?channelId,
      'content': 'spam',
      'matched_keyword': null,
      'matched_content': null,
    });
    return executions.single;
  }

  test('an alert gives its channel', () async {
    final execution = await execute({
      'type': 2,
      'metadata': {'channel_id': '1100000000000000002'},
    });

    expect(execution.action.metadata?.channelId, '1100000000000000002');
    expect(execution.action.metadata?.duration, isNull);
  });

  test('a timeout gives its duration', () async {
    final execution = await execute({
      'type': 3,
      'metadata': {'duration_seconds': 60},
    });

    expect(execution.action.metadata?.duration, 60);
  });

  test('an action without a metadata', () async {
    final execution = await execute({
      'type': 1,
      'metadata': <String, Object>{},
    });

    expect(execution.action.type, ActionType.blockMessage);
    expect(execution.action.metadata, isNull);
  });

  test('an execution outside a channel', () async {
    final execution = await execute({'type': 4}, channelId: null);

    expect(execution.channelId, isNull);
  });
}
