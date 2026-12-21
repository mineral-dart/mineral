import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:test/test.dart';

import '../../helpers/fake_logger.dart';
import '../../helpers/fake_websocket_orchestrator.dart';

final class _Sent implements Exception {}

final class _FakeChannelPart implements ChannelPartContract {
  Object? id;
  String? recipientId;
  PrivateChannel? result;

  @override
  Future<PrivateChannel?> createPrivateChannel(
    Object id,
    String recipientId,
  ) async {
    this.id = id;
    this.recipientId = recipientId;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeMessagePart implements MessagePartContract {
  String? guildId;
  String? channelId;
  MessageBuilder? builder;

  @override
  Future<T> send<T extends Message>(
    String? guildId,
    String channelId,
    MessageBuilder builder,
  ) async {
    this.guildId = guildId;
    this.channelId = channelId;
    this.builder = builder;
    throw _Sent();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeUserPart implements UserPartContract {
  Object? id;
  bool? force;
  User? result;

  @override
  Future<User?> get(Object id, bool force) async {
    this.id = id;
    this.force = force;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore implements DataStoreContract {
  @override
  final ChannelPartContract channel;

  @override
  final MessagePartContract message;

  @override
  final UserPartContract user;

  _FakeDataStore(this.channel, this.message, this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

PrivateChannel _privateChannel(EntityContext ctx) => PrivateChannel(
  ChannelProperties(
    ctx: ctx,
    id: Snowflake('555'),
    type: ChannelType.dm,
    name: 'dm',
    description: null,
    guildId: null,
    categoryId: null,
    position: null,
    nsfw: false,
    lastMessageId: null,
    bitrate: null,
    userLimit: null,
    rateLimitPerUser: null,
    recipients: [],
    icon: null,
    ownerId: null,
    applicationId: null,
    lastPinTimestamp: null,
    rtcRegion: null,
    videoQualityMode: null,
    messageCount: null,
    memberCount: null,
    defaultAutoArchiveDuration: null,
    permissions: [],
    flags: null,
    totalMessageSent: null,
    available: null,
    appliedTags: [],
    defaultReactions: null,
    defaultSortOrder: null,
    defaultForumLayout: null,
    threads: ThreadsManager(null, null, ctx: ctx),
  ),
);

User _user(EntityContext ctx) => User(
  ctx: ctx,
  id: Snowflake('42'),
  username: 'bob',
  discriminator: '0',
  avatar: null,
  bot: false,
  system: false,
  mfaEnabled: null,
  locale: null,
  verified: null,
  email: null,
  flags: null,
  premiumType: null,
  publicFlags: null,
  assets: UserAssets(avatar: null, avatarDecoration: null, banner: null),
  createdAt: null,
  presence: null,
);

Member _member(EntityContext ctx) => Member(
  ctx: ctx,
  id: Snowflake('42'),
  username: 'bob',
  nickname: null,
  globalName: null,
  discriminator: '0',
  assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
  flags: MemberFlagsManager([], ctx: ctx),
  premiumSince: null,
  publicFlags: 0,
  roles: MemberRoleManager([], Snowflake('7'), Snowflake('42'), ctx: ctx),
  isBot: false,
  isPending: false,
  timeout: MemberTimeout(duration: null),
  mfaEnabled: false,
  locale: null,
  premiumType: PremiumTier.none,
  joinedAt: null,
  permissions: Permissions.fromInt(0),
  accentColor: null,
  guildId: Snowflake('7'),
);

void main() {
  group('direct messages', () {
    late _FakeChannelPart channelPart;
    late _FakeMessagePart messagePart;
    late _FakeUserPart userPart;
    late EntityContext ctx;

    setUp(() {
      channelPart = _FakeChannelPart();
      messagePart = _FakeMessagePart();
      userPart = _FakeUserPart();
      ctx = EntityContext(
        datastore: _FakeDataStore(channelPart, messagePart, userPart),
        wss: FakeWebsocketOrchestrator(),
        logger: FakeLogger(),
        runtimeState: RuntimeState(),
      );
    });

    test('PrivateChannel.send posts the builder to the channel', () async {
      final builder = MessageBuilder.text('hello');

      await expectLater(
        _privateChannel(ctx).send<Message>(builder),
        throwsA(isA<_Sent>()),
      );

      expect(messagePart.channelId, equals('555'));
      expect(messagePart.guildId, isNull);
      expect(messagePart.builder, same(builder));
    });

    test('User.createDm opens the private channel for the user', () async {
      final dm = _privateChannel(ctx);
      channelPart.result = dm;

      final result = await _user(ctx).createDm();

      expect(result, same(dm));
      expect(channelPart.recipientId, equals('42'));
    });

    test('User.createDm throws when the channel cannot be opened', () async {
      await expectLater(_user(ctx).createDm(), throwsA(isA<StateError>()));
    });

    test('Member.createDm opens the private channel for the member', () async {
      final dm = _privateChannel(ctx);
      channelPart.result = dm;

      final result = await _member(ctx).createDm();

      expect(result, same(dm));
      expect(channelPart.recipientId, equals('42'));
    });

    test('Member.createDm throws when the channel cannot be opened', () async {
      await expectLater(_member(ctx).createDm(), throwsA(isA<StateError>()));
    });

    test('Member.resolveUser returns the user with the member id', () async {
      final user = _user(ctx);
      userPart.result = user;

      final result = await _member(ctx).resolveUser();

      expect(result, same(user));
      expect(userPart.id, equals('42'));
      expect(userPart.force, isFalse);
    });

    test('Member.resolveUser forwards force', () async {
      userPart.result = _user(ctx);

      await _member(ctx).resolveUser(force: true);

      expect(userPart.force, isTrue);
    });

    test('Member.resolveUser throws when the user is unknown', () async {
      await expectLater(_member(ctx).resolveUser(), throwsA(isA<StateError>()));
    });
  });
}
