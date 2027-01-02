import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_serializer.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';

final class _FakeUserPart implements UserPartContract {
  final List<Object> asked = [];

  @override
  Future<User?> get(Object id, {bool force = false}) async {
    asked.add(id);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore(@override final UserPartContract user)
    implements DataStoreContract {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

const _types = {
  'PublicThreadChannel': 11,
  'PrivateThreadChannel': 12,
  'announcement thread': 10,
};

void main() {
  late _FakeUserPart users;
  late ChannelSerializer serializer;

  setUp(() {
    users = _FakeUserPart();
    serializer = ChannelSerializer(
      FakeMarshaller(cache: FakeCacheProvider()),
      EntityContext(
        datastore: _FakeDataStore(users),
        wss: FakeWebsocketOrchestrator(),
        logger: FakeLogger(),
        runtimeState: RuntimeState(),
      ),
    );
  });

  Future<ThreadChannel> build(Map<String, dynamic> raw) async =>
      await serializer.serialize(await serializer.normalize(raw))
          as ThreadChannel;

  Map<String, dynamic> minimal(int type) => {
    'id': '300000000000000001',
    'type': type,
    'guild_id': '200000000000000001',
  };

  Map<String, dynamic> full(int type) => {
    ...minimal(type),
    'name': 'incident',
    'parent_id': '100000000000000001',
    'owner_id': '111000111000111000',
    'last_message_id': '400000000000000001',
    'last_pin_timestamp': '2024-06-01T12:00:00.000Z',
    'rate_limit_per_user': 5,
    'message_count': 12,
    'member_count': 4,
    'total_message_sent': 15,
    'flags': 2,
    'thread_metadata': {
      'archived': true,
      'archive_timestamp': '2024-06-02T12:00:00.000Z',
      'auto_archive_duration': 1440,
      'locked': true,
    },
  };

  for (final MapEntry(key: label, value: type) in _types.entries) {
    group(label, () {
      test('no getter throws on a minimal payload', () async {
        final thread = await build(minimal(type));

        expect(thread.name, '');
        expect(thread.position, 0);
        expect(thread.parentId, isNull);
        expect(thread.ownerId, isNull);
        expect(thread.lastMessageId, isNull);
        expect(thread.lastPinTimestamp, isNull);
        expect(thread.rateLimitPerUser, 0);
        expect(thread.messageCount, 0);
        expect(thread.memberCount, 0);
        expect(thread.totalMessageSent, 0);
        expect(thread.flags, 0);
        expect(thread.metadata.archived, isFalse);
        expect(thread.permissions, isEmpty);
        expect(() => thread.messages, returnsNormally);
        expect(() => thread.methods, returnsNormally);
      });

      test('keeps its fields through the cached payload', () async {
        final thread = await build(full(type));
        final cached = await serializer.deserialize(thread);
        final again = await serializer.serialize(cached) as ThreadChannel;

        expect(again.runtimeType, thread.runtimeType);
        expect(again.name, 'incident');
        expect(again.parentId?.value, '100000000000000001');
        expect(again.ownerId?.value, '111000111000111000');
        expect(again.lastMessageId?.value, '400000000000000001');
        expect(again.lastPinTimestamp, DateTime.utc(2024, 6, 1, 12));
        expect(again.rateLimitPerUser, 5);
        expect(again.messageCount, 12);
        expect(again.memberCount, 4);
        expect(again.totalMessageSent, 15);
        expect(again.flags, 2);
        expect(again.metadata.archived, isTrue);
        expect(again.metadata.locked, isTrue);
        expect(again.metadata.autoArchiveDuration, 1440);
        expect(again.metadata.archiveTimestamp, DateTime.utc(2024, 6, 2, 12));
      });

      test('a minimal payload survives the round trip', () async {
        final thread = await build(minimal(type));
        final again = await serializer.serialize(
          await serializer.deserialize(thread),
        ) as ThreadChannel;

        expect(again.ownerId, isNull);
        expect(again.lastPinTimestamp, isNull);
        expect(again.messageCount, 0);
      });

      test('resolveOwner is null without an owner id', () async {
        final thread = await build(minimal(type));

        expect(await thread.resolveOwner(), isNull);
        expect(users.asked, isEmpty);
      });

      test(
        'resolveOwner is null when Discord does not know the user',
        () async {
          final thread = await build(full(type));

          expect(await thread.resolveOwner(), isNull);
          expect(users.asked, ['111000111000111000']);
        },
      );
    });
  }

  test('the classes are threads and keep their own type', () async {
    expect(await build(minimal(11)), isA<PublicThreadChannel>());
    expect(await build(minimal(10)), isA<PublicThreadChannel>());
    expect(await build(minimal(12)), isA<PrivateThreadChannel>());
  });

  test('a thread patches like Discord accepts', () {
    final builder = ChannelBuilder.thread(.guildPublicThread)
      ..setAutoArchiveDuration(const Duration(minutes: 60));

    expect(builder.build()['auto_archive_duration'], 60);
  });
}
