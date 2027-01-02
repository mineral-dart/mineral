import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/mocks.dart';
import '../packets/helpers/packet_test_helpers.dart';

class _MockMemberPart extends Mock implements MemberPartContract;

class _MockGuildPart extends Mock implements GuildPartContract;

class _MockUserPart extends Mock implements UserPartContract;

User _user(EntityContext ctx, String id) => User(
  ctx: ctx,
  id: Snowflake.parse(id),
  username: 'user$id',
  discriminator: '0',
  avatar: null,
  bot: false,
  system: false,
  mfaEnabled: false,
  locale: 'en-US',
  verified: true,
  email: null,
  flags: 0,
  premiumType: .none,
  publicFlags: 0,
  assets: UserAssets(avatar: null, avatarDecoration: null, banner: null),
  createdAt: DateTime.now(),
  presence: null,
);

Member _member(EntityContext ctx, String id, String guildId) => Member(
  ctx: ctx,
  id: Snowflake.parse(id),
  username: 'user$id',
  nickname: null,
  globalName: null,
  discriminator: '0',
  assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
  flags: MemberFlagsManager([], ctx: ctx),
  premiumSince: null,
  publicFlags: 0,
  roles: MemberRoleManager(
    [],
    Snowflake.parse(guildId),
    Snowflake.parse(id),
    ctx: ctx,
  ),
  isBot: false,
  isPending: false,
  timeout: MemberTimeout(duration: null),
  mfaEnabled: false,
  locale: null,
  premiumType: .none,
  joinedAt: null,
  permissions: Permissions.fromInt(0),
  accentColor: null,
  guildId: Snowflake.parse(guildId),
);

const _invokerId = '80351110224678912';
const _targetId = '82198898841029460';
const _guildId = '41771983423143937';
const _channelId = '155101607195836416';

Map<String, dynamic> _discordUser(String id) => {
  'id': id,
  'username': 'nelly',
  'discriminator': '0',
  'global_name': 'Nelly',
  'avatar': '8342729096ea3675442027381ff50dfe',
  'bot': false,
};

Map<String, dynamic> _base(int type, Map<String, dynamic> resolved) => {
  'id': '786008729715212338',
  'application_id': '775799577604522054',
  'token': 'aW50ZXJhY3Rpb246Nzg2MDA4',
  'version': 1,
  'type': 2,
  'channel_id': _channelId,
  'data': {
    'id': '771825006014889984',
    'name': 'Inspect',
    'type': type,
    'target_id': _targetId,
    'resolved': resolved,
  },
};

Map<String, dynamic> _guildInvoker() => {
  'guild_id': _guildId,
  'member': {
    'user': _discordUser(_invokerId),
    'roles': ['539082325061263360'],
    'joined_at': '2015-04-26T06:26:56.936000+00:00',
    'deaf': false,
    'mute': false,
    'flags': 0,
    'permissions': '2147483647',
  },
};

Map<String, dynamic> _dmInvoker() => {'user': _discordUser(_invokerId)};

Map<String, dynamic> _targetMessage() => {
  'id': _targetId,
  'channel_id': _channelId,
  'author': _discordUser('53908232506183680'),
  'content': 'hello',
  'timestamp': '2017-07-11T17:27:07.218000+00:00',
  'edited_timestamp': null,
  'tts': false,
  'mention_everyone': false,
  'mentions': [],
  'mention_roles': [],
  'attachments': [],
  'embeds': [],
  'pinned': false,
  'type': 0,
};

void main() {
  late MockDataStore ds;
  late _MockMemberPart memberPart;
  late _MockGuildPart guildPart;
  late MockChannelPart channelPart;
  late _MockUserPart userPart;
  late EntityContext ctx;

  setUp(() {
    ctx = fakeEntityContext();
    ds = MockDataStore();
    memberPart = _MockMemberPart();
    guildPart = _MockGuildPart();
    channelPart = MockChannelPart();
    userPart = _MockUserPart();
    when(() => ds.member).thenReturn(memberPart);
    when(() => ds.guild).thenReturn(guildPart);
    when(() => ds.channel).thenReturn(channelPart);
    when(() => ds.user).thenReturn(userPart);
    when(() => guildPart.get(any(), force: any(named: 'force')))
        .thenAnswer((_) async => buildMinimalGuild(_guildId, ctx));
    when(() => channelPart.get<Channel>(any(), force: any(named: 'force')))
        .thenAnswer((_) async => null);
    when(
      () => userPart.get(any(), force: any(named: 'force')),
    ).thenAnswer((i) async => _user(ctx, i.positionalArguments[0].toString()));
    when(() => memberPart.get(any(), any(), force: any(named: 'force')))
        .thenAnswer((i) async {
          return _member(
            ctx,
            i.positionalArguments[1].toString(),
            i.positionalArguments[0].toString(),
          );
        });
  });

  Map<String, dynamic> userResolved() => {
    'users': {_targetId: _discordUser(_targetId)},
  };

  Map<String, dynamic> messageResolved() => {
    'messages': {_targetId: _targetMessage()},
  };

  group('UserCommandContext', () {
    Future<UserCommandContext> build(Map<String, dynamic> payload) =>
        UserCommandContext.fromMap(FakeMarshaller(), ds, ctx, payload);

    test('guild payload exposes the invoking user and member', () async {
      final context = await build({
        ..._base(2, userResolved()),
        ..._guildInvoker(),
      });

      expect(context.user.id.value, _invokerId);
      expect(context.member?.id.value, _invokerId);
      expect(context.target.id.value, _targetId);
      expect(context.targetMember?.id.value, _targetId);
      verifyNever(() => userPart.get(any(), force: any(named: 'force')));
      verifyNever(
        () => memberPart.get(_guildId, _invokerId, force: any(named: 'force')),
      );
    });

    test('DM payload exposes the invoking user without a member', () async {
      final context = await build({
        ..._base(2, userResolved()),
        ..._dmInvoker(),
      });

      expect(context.user.id.value, _invokerId);
      expect(context.member, isNull);
      expect(context.targetMember, isNull);
      verifyNever(
        () => memberPart.get(any(), any(), force: any(named: 'force')),
      );
    });

    test('payload without user nor member throws StateError', () async {
      expect(() => build(_base(2, userResolved())), throwsStateError);
    });
  });

  group('MessageCommandContext', () {
    Future<MessageCommandContext> build(Map<String, dynamic> payload) =>
        MessageCommandContext.fromMap(FakeMarshaller(), ds, ctx, payload);

    test('guild payload exposes the invoking user and member', () async {
      final context = await build({
        ..._base(3, messageResolved()),
        ..._guildInvoker(),
      });

      expect(context.user.id.value, _invokerId);
      expect(context.member?.id.value, _invokerId);
      expect(context.target.id.value, _targetId);
      verifyNever(
        () => memberPart.get(any(), any(), force: any(named: 'force')),
      );
    });

    test('DM payload exposes the invoking user without a member', () async {
      final context = await build({
        ..._base(3, messageResolved()),
        ..._dmInvoker(),
      });

      expect(context.user.id.value, _invokerId);
      expect(context.member, isNull);
      verifyNever(
        () => memberPart.get(any(), any(), force: any(named: 'force')),
      );
    });

    test('payload without user nor member throws StateError', () async {
      expect(() => build(_base(3, messageResolved())), throwsStateError);
    });
  });
}
