import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/fake_member.dart';
import '../helpers/fake_user.dart';
import '../helpers/mocks.dart';

final _id = Snowflake('1');
final _application = Snowflake('2');
final _guild = Snowflake('7');
final _user = Snowflake('42');
final _channel = Snowflake('600');
final _message = Snowflake('500');

void main() {
  final ctx = fakeEntityContext(dataStore: MockDataStore());
  final details = InteractionDetails({
    'member': {
      'user': {'id': '42'},
    },
    'guild_id': '7',
    'channel_id': '600',
  });
  final privateDetails = InteractionDetails({
    'user': {'id': '42'},
    'channel_id': '600',
  });

  group('ButtonContext', () {
    test('gives the member and the ids in a guild', () {
      final ButtonContext context = GuildButtonContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'button',
        channelId: _channel,
        messageId: _message,
        ctx: ctx,
        member: fakeMember(ctx),
        details: details,
      );

      expect(context.userId, _user);
      expect(context.guildId, _guild);
      expect(context.member?.id, _user);
      expect(context.user, isNull);
      expect(context.channelId, _channel);
      expect(context.messageId, _message);
    });

    test('gives the user and no guild in a private channel', () async {
      final user = await fakeUser('42');
      final ButtonContext context = PrivateButtonContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'button',
        channelId: _channel,
        messageId: _message,
        ctx: ctx,
        user: user,
        details: privateDetails,
      );

      expect(context.userId, _user);
      expect(context.guildId, isNull);
      expect(context.member, isNull);
      expect(context.user, user);
      expect(await context.resolveGuild(), isNull);
    });
  });

  test('ModalContext gives the member and the guild id', () {
    final ModalContext context = GuildModalContext(
      id: _id,
      applicationId: _application,
      token: 'token',
      version: 1,
      customId: 'modal',
      ctx: ctx,
      member: fakeMember(ctx),
      details: details,
    );

    expect(context.userId, _user);
    expect(context.guildId, _guild);
    expect(context.channelId, _channel);
    expect(context.member?.id, _user);
    expect(context.user, isNull);
  });

  group('SelectContext', () {
    test('gives the ids in a guild', () {
      final SelectContext context = GuildSelectContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'menu',
        messageId: _message,
        member: fakeMember(ctx),
        channelId: _channel,
        ctx: ctx,
        details: details,
      );

      expect(context.userId, _user);
      expect(context.guildId, _guild);
      expect(context.member?.id, _user);
      expect(context.user, isNull);
      expect(context.channelId, _channel);
      expect(context.messageId, _message);
    });

    test('gives the user and no guild in a private channel', () async {
      final user = await fakeUser('42');
      final SelectContext context = PrivateSelectContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'menu',
        messageId: _message,
        user: user,
        channelId: _channel,
        ctx: ctx,
        details: privateDetails,
      );

      expect(context.userId, _user);
      expect(context.guildId, isNull);
      expect(context.member, isNull);
      expect(context.user, user);
      expect(await context.resolveGuild(), isNull);
    });
  });
}
