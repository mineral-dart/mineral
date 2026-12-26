import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/mocks.dart';

final _id = Snowflake('1');
final _application = Snowflake('2');
final _guild = Snowflake('7');
final _user = Snowflake('42');
final _channel = Snowflake('600');
final _message = Snowflake('500');

Member _member(EntityContext ctx) => Member(
  ctx: ctx,
  id: _user,
  username: 'bob',
  nickname: null,
  globalName: null,
  discriminator: '0',
  assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
  flags: MemberFlagsManager([], ctx: ctx),
  premiumSince: null,
  publicFlags: 0,
  roles: MemberRoleManager([], _guild, _user, ctx: ctx),
  isBot: false,
  isPending: false,
  timeout: MemberTimeout(duration: null),
  mfaEnabled: false,
  locale: null,
  premiumType: PremiumTier.none,
  joinedAt: null,
  permissions: Permissions.fromInt(0),
  accentColor: null,
  guildId: _guild,
);

void main() {
  final ctx = fakeEntityContext(dataStore: MockDataStore());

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
        member: _member(ctx),
      );

      expect(context.guildId, _guild);
      expect(context.member?.id, _user);
      expect(context.channelId, _channel);
      expect(context.messageId, _message);
    });

    test('has no guild nor member in a private channel', () {
      final ButtonContext context = PrivateButtonContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'button',
        authorId: _user,
        channelId: _channel,
        messageId: _message,
        ctx: ctx,
      );

      expect(context.guildId, isNull);
      expect(context.member, isNull);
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
      member: _member(ctx),
    );

    expect(context.guildId, _guild);
    expect(context.member?.id, _user);
  });

  group('SelectContext', () {
    test('gives the ids in a guild', () {
      final SelectContext context = GuildSelectContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'menu',
        guildId: _guild,
        messageId: _message,
        memberId: _user,
        channelId: _channel,
        ctx: ctx,
      );

      expect(context.guildId, _guild);
      expect(context.memberId, _user);
      expect(context.channelId, _channel);
      expect(context.messageId, _message);
    });

    test('has no guild nor member in a private channel', () async {
      final SelectContext context = PrivateSelectContext(
        id: _id,
        applicationId: _application,
        token: 'token',
        version: 1,
        customId: 'menu',
        messageId: _message,
        userId: _user,
        channelId: _channel,
        ctx: ctx,
      );

      expect(context.guildId, isNull);
      expect(context.memberId, isNull);
      expect(await context.resolveMember(), isNull);
    });
  });
}
