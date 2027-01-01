import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

final class _RunInGuild(
  final Future<void> Function(GuildCommandContext ctx) _act,
) implements CommandDeclaration {
  Future<void> handle(GuildCommandContext ctx, CommandOptions options) =>
      _act(ctx);

  @override
  CommandDeclarationBuilder build() => CommandDeclarationBuilder()
    ..setName('run')
    ..setDescription('Runs the handler of the test')
    ..setHandle(handle);
}

Future<void> runInGuild(
  TestBot bot,
  TestGuild guild,
  Future<void> Function(GuildCommandContext ctx) act, {
  TestUser? invokedBy,
}) async {
  bot.client.register<_RunInGuild>(() => _RunInGuild(act));
  await bot.simulateCommand(
    'run',
    invokedBy: invokedBy ?? TestUserBuilder().build(),
    in_: guild,
  );
  expect(bot.errors, isEmpty);
}
