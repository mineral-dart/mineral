import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_test/mineral_test.dart';

/// Sends a welcome message to a configured channel when a member joins.
final class WelcomeListener extends OnMemberJoinListener {
  /// Channel id where the welcome message is sent.
  static const welcomeChannelId = '1100000000000000099';

  @override
  Future<void> handle(TestGuild guild, TestMember member) async {
    final dataStore = ioc.resolve<DataStoreContract>();
    final builder = MessageBuilder.text(
      'hello ${member.user.username}, welcome to ${guild.name}!',
    );
    await dataStore.message.send(guild.id, welcomeChannelId, builder);
  }
}
