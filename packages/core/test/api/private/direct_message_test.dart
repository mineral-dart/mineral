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

final class _FakeDataStore implements DataStoreContract {
  @override
  final ChannelPartContract channel;

  @override
  final MessagePartContract message;

  _FakeDataStore(this.channel, this.message);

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

void main() {
  group('direct messages', () {
    late _FakeChannelPart channelPart;
    late _FakeMessagePart messagePart;
    late EntityContext ctx;

    setUp(() {
      channelPart = _FakeChannelPart();
      messagePart = _FakeMessagePart();
      ctx = EntityContext(
        datastore: _FakeDataStore(channelPart, messagePart),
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
  });
}
