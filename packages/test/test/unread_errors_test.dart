import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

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

void main() {
  late TestBot bot;
  late TestUser user;

  setUp(() async {
    bot = await TestBot.create();
    user = TestUserBuilder().build();
    bot.client.register<_Boom>(_Boom.new);
  });

  test('dispose throws when a handler error was never read', () async {
    await bot.dispose();
    final outer = IocContainer();
    final restoreOuter = scopedIoc(outer);
    addTearDown(restoreOuter);
    final inner = await TestBot.create();
    inner.client.register<_Boom>(_Boom.new);
    await inner.simulateCommand('boom', invokedBy: user);

    await expectLater(
      inner.dispose(),
      throwsA(
        isA<UnreadHandlerErrors>()
            .having((e) => e.errors.single.commandName, 'source', 'boom')
            .having((e) => '$e', 'message', contains('command exploded'))
            .having((e) => '$e', 'source', contains('boom'))
            .having((e) => '$e', 'trace', contains('.dart')),
      ),
    );

    expect(ioc, same(outer));
  });

  test('reading bot.errors marks the errors as read', () async {
    await bot.simulateCommand('boom', invokedBy: user);

    expect(bot.errors.single.commandName, 'boom');

    await bot.dispose();
  });

  test('an error collected after the read is still reported', () async {
    await bot.simulateCommand('boom', invokedBy: user);
    expect(bot.errors, hasLength(1));
    await bot.simulateCommand('boom', invokedBy: user);

    await expectLater(
      bot.dispose(),
      throwsA(
        isA<UnreadHandlerErrors>().having(
          (e) => e.errors,
          'errors',
          hasLength(1),
        ),
      ),
    );
  });

  test('dispose without errors does not throw', () async {
    await bot.dispose();
  });
}
