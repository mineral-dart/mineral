import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_orchestrator.dart';

final class _FakeChannel extends Fake implements Channel;

final class _FakeChannelPart implements ChannelPartContract {
  Channel? answer;
  Object? id;
  Object? guildId;
  String? reason;
  Map<String, dynamic>? body;

  @override
  Future<T> update<T extends Channel>(
    Object id,
    ChannelBuilderContract builder, {
    Object? guildId,
    String? reason,
  }) async {
    this.id = id;
    this.guildId = guildId;
    this.reason = reason;
    body = builder.build();
    return (answer ?? _FakeChannel()) as T;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore(@override final ChannelPartContract channel)
    implements DataStoreContract {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

ThreadMetadata _metadata() =>
    ThreadMetadata(archived: false, autoArchiveDuration: 60, locked: false);

ChannelProperties _properties(EntityContext ctx, ChannelType type, String id) =>
    ChannelProperties(
      ctx: ctx,
      id: Snowflake(id),
      type: type,
      name: 'incident',
      description: null,
      guildId: Snowflake('111'),
      categoryId: Snowflake('222'),
      position: null,
      nsfw: false,
      lastMessageId: null,
      bitrate: null,
      userLimit: null,
      rateLimitPerUser: null,
      recipients: [],
      icon: null,
      ownerId: '42',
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
    );

PublicThreadChannel _publicThread(EntityContext ctx) => PublicThreadChannel(
  _properties(ctx, .guildPublicThread, '777'),
  _metadata(),
);

PrivateThreadChannel _privateThread(EntityContext ctx) => PrivateThreadChannel(
  _properties(ctx, .guildPrivateThread, '888'),
  _metadata(),
);

void main() {
  group('ThreadChannelBuilder', () {
    test('setArchived and setLocked emit archived and locked', () {
      final builder = ChannelBuilder.thread(.guildPublicThread)
        ..setArchived(true)
        ..setLocked(false);

      final json = builder.build();

      expect(json['archived'], isTrue);
      expect(json['locked'], isFalse);
    });

    test('archived and locked are absent when not set', () {
      final json = ChannelBuilder.thread(.guildPublicThread).build();

      expect(json.containsKey('archived'), isFalse);
      expect(json.containsKey('locked'), isFalse);
    });
  });

  group('thread archive and lock', () {
    late _FakeChannelPart channelPart;
    late EntityContext ctx;

    T answering<T extends Channel>(T channel) {
      channelPart.answer = channel;
      return channel;
    }

    setUp(() {
      channelPart = _FakeChannelPart();
      ctx = EntityContext(
        datastore: _FakeDataStore(channelPart),
        wss: FakeWebsocketOrchestrator(),
        logger: FakeLogger(),
        runtimeState: RuntimeState(),
      );
    });

    test('PublicThreadChannel.setArchived patches archived only', () async {
      final thread = _publicThread(ctx);
      final updated = await answering(thread)
          .setArchived(true, reason: 'resolved');

      expect(updated, same(thread));

      expect(channelPart.id, equals('777'));
      expect(channelPart.guildId, equals('111'));
      expect(channelPart.reason, equals('resolved'));
      expect(channelPart.body, equals({'archived': true}));
    });

    test('PublicThreadChannel.setLocked patches locked only', () async {
      await answering(_publicThread(ctx)).setLocked(true);

      expect(channelPart.id, equals('777'));
      expect(channelPart.reason, isNull);
      expect(channelPart.body, equals({'locked': true}));
    });

    test('PrivateThreadChannel.setArchived patches archived only', () async {
      await answering(_privateThread(ctx))
          .setArchived(false, reason: 'reopened');

      expect(channelPart.id, equals('888'));
      expect(channelPart.reason, equals('reopened'));
      expect(channelPart.body, equals({'archived': false}));
    });

    test('PrivateThreadChannel.setLocked patches locked only', () async {
      await answering(_privateThread(ctx)).setLocked(false);

      expect(channelPart.id, equals('888'));
      expect(channelPart.body, equals({'locked': false}));
    });

    test(
      'setAutoArchiveDuration patches the minutes on both classes',
      () async {
        await answering(_publicThread(ctx))
            .setAutoArchiveDuration(const Duration(hours: 24), reason: 'quiet');

        expect(channelPart.id, equals('777'));
        expect(channelPart.reason, equals('quiet'));
        expect(channelPart.body, equals({'auto_archive_duration': 1440}));

        await answering(_privateThread(ctx))
            .setAutoArchiveDuration(const Duration(hours: 1));

        expect(channelPart.id, equals('888'));
        expect(channelPart.body, equals({'auto_archive_duration': 60}));
      },
    );

    test('a private thread patches with the guild of the thread', () async {
      await answering(_privateThread(ctx)).setArchived(true);

      expect(channelPart.guildId, equals('111'));
    });
  });
}
