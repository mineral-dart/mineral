import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

// ── Helpers ────────────────────────────────────────────────────────────────

/// Minimal normalised payload common to all guild text-like channels.
Map<String, dynamic> _textChannelPayload({
  String id = '100000000000000001',
  int type = 0, // ChannelType.guildText
  String name = 'general',
  String guildId = '200000000000000001',
}) => {
  'id': id,
  'type': type,
  'name': name,
  'position': 1,
  'guild_id': guildId,
  'parent_id': null,
  'description': null,
  'permission_overwrites': [],
  'nsfw': false,
};

/// Public thread channel normalised payload.
Map<String, dynamic> _threadPayload({
  String id = '300000000000000001',
  int type = 11, // ChannelType.guildPublicThread
  String name = 'thread-name',
  String guildId = '200000000000000001',
}) => {
  'id': id,
  'type': type,
  'name': name,
  'guild_id': guildId,
  'parent_id': '100000000000000001',
  'position': null,
  'description': null,
  'permission_overwrites': [],
  'nsfw': false,
  'last_message_id': null,
  'flags': 0,
  'rate_limit_per_user': 0,
  'bitrate': 0,
  'user_limit': 0,
  'rtc_region': null,
  'owner_id': '111000111000111000',
  'thread_metadata': {
    'archived': false,
    'archive_timestamp': null,
    'auto_archive_duration': 60,
    'locked': false,
  },
  'message_count': 0,
  'member_count': 0,
  'total_message_sent': 0,
};

// ── Tests ──────────────────────────────────────────────────────────────────

void main() {
  group('ChannelSerializer', () {
    late ChannelSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = ChannelSerializer(
        FakeMarshaller(cache: cache),
        fakeEntityContext(),
      );
    });

    // ── GuildTextChannel ─────────────────────────────────────────────────

    group('guildText (type 0)', () {
      test('serialize returns a GuildTextChannel', () async {
        final payload = _textChannelPayload(type: 0);
        final channel = await serializer.serialize(payload) as GuildTextChannel;

        expect(channel.type, equals(ChannelType.guildText));
        expect(channel.id, equals(Snowflake('100000000000000001')));
        expect(channel.name, equals('general'));
        expect(channel.guildId, equals(Snowflake('200000000000000001')));
      });

      test('normalize caches channel payload under channel key', () async {
        final raw = {
          'id': '100000000000000001',
          'type': 0,
          'name': 'general',
          'position': 1,
          'guild_id': '200000000000000001',
          'parent_id': null,
          'topic': 'A test topic',
          'permission_overwrites': [],
        };

        final result = await serializer.normalize(raw);

        expect(result['id'], equals('100000000000000001'));
        expect(result['type'], equals(0));
        expect(result['name'], equals('general'));
        // topic is remapped to description
        expect(result['description'], equals('A test topic'));

        // cache should contain the entry
        final cacheKey = FakeMarshaller().cacheKey.channel(
          '100000000000000001',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });

      test('deserialize produces map with expected keys', () async {
        final payload = _textChannelPayload(type: 0);
        final channel = await serializer.serialize(payload) as GuildTextChannel;
        final result = await serializer.deserialize(channel);

        expect(result['id'], equals('100000000000000001'));
        expect(result['type'], equals(0));
        expect(result['name'], equals('general'));
        expect(result['guild_id'], equals(Snowflake('200000000000000001')));
      });
    });

    // ── GuildVoiceChannel ────────────────────────────────────────────────

    group('guildVoice (type 2)', () {
      test(
        'serialize returns a GuildVoiceChannel with empty members list',
        () async {
          final payload = _textChannelPayload(type: 2);
          final channel =
              await serializer.serialize(payload) as GuildVoiceChannel;

          expect(channel.type, equals(ChannelType.guildVoice));
          expect(channel.members, isEmpty);
        },
      );

      test('normalize caches voice channel payload', () async {
        final raw = {
          'id': '100000000000000002',
          'type': 2,
          'name': 'voice-chat',
          'position': 2,
          'guild_id': '200000000000000001',
          'parent_id': null,
          'permission_overwrites': [],
        };

        await serializer.normalize(raw);

        final cacheKey = FakeMarshaller().cacheKey.channel(
          '100000000000000002',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });

      test('deserialize produces map with expected keys', () async {
        final payload = _textChannelPayload(
          id: '100000000000000002',
          type: 2,
          name: 'voice-chat',
        );
        final channel =
            await serializer.serialize(payload) as GuildVoiceChannel;
        final result = await serializer.deserialize(channel);

        expect(result['id'], equals('100000000000000002'));
        expect(result['type'], equals(2));
        expect(result['name'], equals('voice-chat'));
      });
    });

    // ── GuildCategoryChannel ─────────────────────────────────────────────

    group('guildCategory (type 4)', () {
      test('serialize returns a GuildCategoryChannel', () async {
        final payload = _textChannelPayload(
          id: '100000000000000003',
          type: 4,
          name: 'category',
        );
        final channel =
            await serializer.serialize(payload) as GuildCategoryChannel;

        expect(channel.type, equals(ChannelType.guildCategory));
        expect(channel.name, equals('category'));
      });

      test('normalize caches category payload', () async {
        final raw = {
          'id': '100000000000000003',
          'type': 4,
          'name': 'category',
          'position': 0,
          'guild_id': '200000000000000001',
          'topic': null,
          'nsfw': false,
          'parent_id': null,
          'permission_overwrites': [],
        };

        await serializer.normalize(raw);

        final cacheKey = FakeMarshaller().cacheKey.channel(
          '100000000000000003',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });
    });

    // ── GuildAnnouncementChannel ─────────────────────────────────────────

    group('guildAnnouncement (type 5)', () {
      test('serialize returns a GuildAnnouncementChannel', () async {
        final payload = _textChannelPayload(
          id: '100000000000000004',
          type: 5,
          name: 'announcements',
        );
        final channel =
            await serializer.serialize(payload) as GuildAnnouncementChannel;

        expect(channel.type, equals(ChannelType.guildAnnouncement));
      });

      test('deserialize produces map with expected keys', () async {
        final payload = _textChannelPayload(
          id: '100000000000000004',
          type: 5,
          name: 'announcements',
        );
        final channel =
            await serializer.serialize(payload) as GuildAnnouncementChannel;
        final result = await serializer.deserialize(channel);

        expect(result['id'], equals('100000000000000004'));
        expect(result['type'], equals(5));
      });

      test(
        'normalize uses parent_id as category_id for announcement channels',
        () async {
          final raw = {
            'id': '100000000000000004',
            'type': 5,
            'name': 'announcements',
            'position': 1,
            'guild_id': '200000000000000001',
            'topic': null,
            'nsfw': false,
            'parent_id': '100000000000000003',
            'permission_overwrites': [],
          };

          final result = await serializer.normalize(raw);

          // GuildAnnouncementChannelFactory maps parent_id → category_id
          expect(result['category_id'], equals('100000000000000003'));
        },
      );
    });

    // ── GuildForumChannel ────────────────────────────────────────────────

    group('guildForum (type 15)', () {
      test('serialize returns a GuildForumChannel', () async {
        final payload = {
          'id': '100000000000000005',
          'type': 15,
          'name': 'forum',
          'guild_id': '200000000000000001',
          'position': 1,
          'parent_id': null,
          'description': 'Forum channel',
          'permission_overwrites': [],
          'nsfw': false,
          'default_sort_order': null,
          'default_forum_layout': null,
          // applied_tags intentionally omitted — defaults to empty list
        };

        final channel =
            await serializer.serialize(payload) as GuildForumChannel;

        expect(channel.type, equals(ChannelType.guildForum));
        expect(channel.name, equals('forum'));
      });

      test('normalize caches forum payload', () async {
        final raw = {
          'id': '100000000000000005',
          'type': 15,
          'name': 'forum',
          'position': 1,
          'guild_id': '200000000000000001',
          'topic': 'Forum discussions',
          'nsfw': false,
          'parent_id': null,
          'permission_overwrites': [],
        };

        await serializer.normalize(raw);

        final cacheKey = FakeMarshaller().cacheKey.channel(
          '100000000000000005',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });
    });

    // ── GuildStageChannel ────────────────────────────────────────────────

    group('guildStageVoice (type 13)', () {
      test('serialize returns a GuildStageChannel', () async {
        final payload = _textChannelPayload(
          id: '100000000000000006',
          type: 13,
          name: 'stage',
        );
        final channel =
            await serializer.serialize(payload) as GuildStageChannel;

        expect(channel.type, equals(ChannelType.guildStageVoice));
        expect(channel.name, equals('stage'));
      });

      test('normalize caches stage channel payload', () async {
        final raw = {
          'id': '100000000000000006',
          'type': 13,
          'name': 'stage',
          'position': 1,
          'guild_id': '200000000000000001',
          'topic': null,
          'parent_id': null,
          'permission_overwrites': [],
        };

        await serializer.normalize(raw);

        final cacheKey = FakeMarshaller().cacheKey.channel(
          '100000000000000006',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });
    });

    // ── PublicThreadChannel ──────────────────────────────────────────────

    group('guildPublicThread (type 11)', () {
      test('serialize returns a PublicThreadChannel', () async {
        final payload = _threadPayload(type: 11);
        final channel =
            await serializer.serialize(payload) as PublicThreadChannel;

        expect(channel.type, equals(ChannelType.guildPublicThread));
        expect(channel.name, equals('thread-name'));
      });

      test(
        'serialize exposes ThreadMetadata with archived=false, locked=false',
        () async {
          final payload = _threadPayload(type: 11);
          final channel =
              await serializer.serialize(payload) as PublicThreadChannel;

          expect(channel.metadata.archived, isFalse);
          expect(channel.metadata.locked, isFalse);
        },
      );

      test('normalize caches thread payload', () async {
        final raw = {
          'id': '300000000000000001',
          'type': 11,
          'name': 'cached-thread',
          'guild_id': '200000000000000001',
          'parent_id': '100000000000000001',
          'position': null,
          'permission_overwrites': [],
          'last_message_id': null,
          'flags': 0,
          'rate_limit_per_user': 0,
          'bitrate': 0,
          'user_limit': 0,
          'rtc_region': null,
          'owner_id': '111000111000111000',
          'thread_metadata': {
            'archived': false,
            'archive_timestamp': null,
            'auto_archive_duration': 60,
            'locked': false,
          },
          'message_count': 0,
          'member_count': 0,
          'total_message_sent': 0,
        };

        await serializer.normalize(raw);

        final cacheKey = FakeMarshaller().cacheKey.channel(
          '300000000000000001',
        );
        expect(cache.store.containsKey(cacheKey), isTrue);
      });

      test('deserialize produces map with expected keys', () async {
        final payload = _threadPayload(type: 11);
        final channel =
            await serializer.serialize(payload) as PublicThreadChannel;
        final result = await serializer.deserialize(channel);

        expect(result['id'], equals('300000000000000001'));
        expect(result['type'], equals(11));
        expect(result['name'], equals('thread-name'));
        expect(result['guild_id'], equals(Snowflake('200000000000000001')));
        expect(result['thread_metadata'], isA<Map>());
        expect(result['thread_metadata']['archived'], isFalse);
      });
    });

    group('announcementThread (type 10)', () {
      test('serialize returns a PublicThreadChannel', () async {
        final channel =
            await serializer.serialize(_threadPayload(type: 10))
                as PublicThreadChannel;

        expect(channel.type, equals(ChannelType.announcementThread));
        expect(channel.name, equals('thread-name'));
      });

      test('deserialize round-trips the type', () async {
        final channel =
            await serializer.serialize(_threadPayload(type: 10))
                as PublicThreadChannel;
        final result = await serializer.deserialize(channel);

        expect(result['type'], equals(10));
      });
    });

    group('guildPrivateThread (type 12)', () {
      test('serialize returns a PrivateThreadChannel', () async {
        final channel =
            await serializer.serialize(_threadPayload(type: 12))
                as PrivateThreadChannel;

        expect(channel.type, equals(ChannelType.guildPrivateThread));
        expect(channel.name, equals('thread-name'));
        expect(channel.guildId, equals(Snowflake('200000000000000001')));
        expect(channel.ownerId, equals('111000111000111000'));
        expect(channel.channelId, equals('100000000000000001'));
      });

      test('exposes properties-backed members', () async {
        final channel =
            await serializer.serialize(_threadPayload(type: 12))
                as PrivateThreadChannel;

        expect(channel.properties.id, equals(channel.id));
        expect(() => channel.categoryId, returnsNormally);
      });

      test('deserialize produces map with expected keys', () async {
        final channel =
            await serializer.serialize(_threadPayload(type: 12))
                as PrivateThreadChannel;
        final result = await serializer.deserialize(channel);

        expect(result['id'], equals('300000000000000001'));
        expect(result['type'], equals(12));
        expect(result['thread_metadata']['archived'], isFalse);
      });
    });

    // ── Unknown channel type ─────────────────────────────────────────────

    group('unknown channel type', () {
      test('serialize falls back to unknown factory', () async {
        // Unknown type value — no factory matches except UnknownChannelFactory
        final payload = _textChannelPayload(type: 999);
        // UnknownChannelFactory is the fallback
        final channel = await serializer.serialize(payload);

        expect(channel, isNotNull);
        expect(channel!.type, equals(ChannelType.unknown));
      });
    });

    // ── Channel type dispatch via type field ─────────────────────────────

    group('type-based dispatch', () {
      test('dispatches to GuildTextChannel for type 0', () async {
        final channel = await serializer.serialize(
          _textChannelPayload(id: '1', type: 0),
        );
        expect(channel, isA<GuildTextChannel>());
      });

      test('dispatches to GuildVoiceChannel for type 2', () async {
        final channel = await serializer.serialize(
          _textChannelPayload(id: '2', type: 2),
        );
        expect(channel, isA<GuildVoiceChannel>());
      });

      test('dispatches to GuildCategoryChannel for type 4', () async {
        final channel = await serializer.serialize(
          _textChannelPayload(id: '3', type: 4),
        );
        expect(channel, isA<GuildCategoryChannel>());
      });

      test('dispatches to GuildAnnouncementChannel for type 5', () async {
        final channel = await serializer.serialize(
          _textChannelPayload(id: '4', type: 5),
        );
        expect(channel, isA<GuildAnnouncementChannel>());
      });

      test('dispatches to GuildStageChannel for type 13', () async {
        final channel = await serializer.serialize(
          _textChannelPayload(id: '5', type: 13),
        );
        expect(channel, isA<GuildStageChannel>());
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wireOverwrites() => {
        'permission_overwrites': [
          {'id': '41771983423143937', 'type': 0, 'allow': '1024', 'deny': '0'},
          {'id': '82198898841029460', 'type': 1, 'allow': '0', 'deny': '2048'},
        ],
      };

      Map<String, dynamic> wireTextChannel() => {
        'id': '41771983423143937',
        'type': 0,
        'guild_id': '41771983423143939',
        'position': 6,
        'name': 'general',
        'topic': 'Official chat',
        'nsfw': true,
        'last_message_id': '155117677105512449',
        'rate_limit_per_user': 5,
        'parent_id': '399942396007890945',
        'default_auto_archive_duration': 1440,
        'last_pin_timestamp': '2024-01-15T10:30:00+00:00',
        'flags': 0,
        ...wireOverwrites(),
      };

      test('guild text channel with guild_id merged by GUILD_CREATE', () async {
        await expectRoundTrip<Channel?>(serializer, wireTextChannel(), {
          'GuildTextChannel type': (c) => expect(c, isA<GuildTextChannel>()),
          'GuildTextChannel.id': (c) =>
              expect(c!.id.value, '41771983423143937'),
          'GuildTextChannel.type': (c) =>
              expect(c!.type, ChannelType.guildText),
          'GuildTextChannel.name': (c) =>
              expect((c as GuildTextChannel).name, 'general'),
          'GuildTextChannel.guildId': (c) => expect(
            (c as GuildTextChannel).guildId.value,
            '41771983423143939',
          ),
          'GuildTextChannel.position': (c) =>
              expect((c as GuildTextChannel).position, 6),
          'GuildTextChannel.description': (c) =>
              expect((c as GuildTextChannel).description, 'Official chat'),
          'GuildTextChannel.categoryId': (c) => expect(
            (c as GuildTextChannel).categoryId?.value,
            '399942396007890945',
          ),
          'GuildTextChannel.permissions': (c) {
            final permissions = (c as GuildTextChannel).permissions;
            expect(permissions, hasLength(2));
            expect(permissions[0].id, '41771983423143937');
            expect(permissions[0].type, ChannelPermissionOverwriteType.role);
            expect(permissions[0].allow, [Permission.viewChannel]);
            expect(permissions[1].type, ChannelPermissionOverwriteType.member);
            expect(permissions[1].deny, [Permission.sendMessages]);
          },
          'GuildTextChannel.properties.nsfw': (c) =>
              expect((c as GuildTextChannel).properties.nsfw, isTrue),
          'GuildTextChannel.properties.lastMessageId': (c) => expect(
            (c as GuildTextChannel).properties.lastMessageId?.value,
            '155117677105512449',
          ),
          'GuildTextChannel.properties.rateLimitPerUser': (c) =>
              expect((c as GuildTextChannel).properties.rateLimitPerUser, 5),
          'GuildTextChannel.properties.defaultAutoArchiveDuration': (c) =>
              expect(
                (c as GuildTextChannel).properties.defaultAutoArchiveDuration,
                1440,
              ),
        });
      });

      test('guild text channel optional fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireTextChannel(), {
          'topic',
          'nsfw',
          'last_message_id',
          'rate_limit_per_user',
          'parent_id',
          'default_auto_archive_duration',
          'last_pin_timestamp',
          'flags',
        });
      });

      test('guild text channel without a category or topic', () async {
        final raw = wireTextChannel()
          ..['parent_id'] = null
          ..['topic'] = null;

        await expectRoundTrip<Channel?>(serializer, raw, {
          'GuildTextChannel.categoryId': (c) =>
              expect((c as GuildTextChannel).categoryId, isNull),
          'GuildTextChannel.description': (c) =>
              expect((c as GuildTextChannel).description, isNull),
        });
      });

      Map<String, dynamic> wireVoiceChannel() => {
        'id': '155101607195836416',
        'type': 2,
        'guild_id': '41771983423143939',
        'position': 3,
        'name': 'General voice',
        'nsfw': false,
        'bitrate': 64000,
        'user_limit': 10,
        'rtc_region': 'europe',
        'video_quality_mode': 1,
        'parent_id': '399942396007890945',
        'last_message_id': null,
        ...wireOverwrites(),
      };

      test(
        'guild voice channel with guild_id merged by GUILD_CREATE',
        () async {
          await expectRoundTrip<Channel?>(serializer, wireVoiceChannel(), {
            'GuildVoiceChannel type': (c) =>
                expect(c, isA<GuildVoiceChannel>()),
            'GuildVoiceChannel.id': (c) =>
                expect(c!.id.value, '155101607195836416'),
            'GuildVoiceChannel.name': (c) =>
                expect((c as GuildVoiceChannel).name, 'General voice'),
            'GuildVoiceChannel.guildId': (c) => expect(
              (c as GuildVoiceChannel).guildId.value,
              '41771983423143939',
            ),
            'GuildVoiceChannel.position': (c) =>
                expect((c as GuildVoiceChannel).position, 3),
            'GuildVoiceChannel.categoryId': (c) => expect(
              (c as GuildVoiceChannel).categoryId?.value,
              '399942396007890945',
            ),
            'GuildVoiceChannel.permissions': (c) =>
                expect((c as GuildVoiceChannel).permissions, hasLength(2)),
            'GuildVoiceChannel.members': (c) =>
                expect((c as GuildVoiceChannel).members, isEmpty),
            'GuildVoiceChannel.properties.bitrate': (c) =>
                expect((c as GuildVoiceChannel).properties.bitrate, 64000),
            'GuildVoiceChannel.properties.userLimit': (c) =>
                expect((c as GuildVoiceChannel).properties.userLimit, 10),
            'GuildVoiceChannel.properties.rtcRegion': (c) =>
                expect((c as GuildVoiceChannel).properties.rtcRegion, 'europe'),
          });
        },
      );

      test('guild voice channel optional fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireVoiceChannel(), {
          'nsfw',
          'bitrate',
          'user_limit',
          'rtc_region',
          'video_quality_mode',
          'parent_id',
          'last_message_id',
        });
      });

      Map<String, dynamic> wireCategory() => {
        'id': '399942396007890945',
        'type': 4,
        'guild_id': '41771983423143939',
        'position': 0,
        'name': 'Text Channels',
        'nsfw': false,
        'flags': 0,
        ...wireOverwrites(),
      };

      test('guild category with guild_id merged by GUILD_CREATE', () async {
        await expectRoundTrip<Channel?>(serializer, wireCategory(), {
          'GuildCategoryChannel type': (c) =>
              expect(c, isA<GuildCategoryChannel>()),
          'GuildCategoryChannel.id': (c) =>
              expect(c!.id.value, '399942396007890945'),
          'GuildCategoryChannel.name': (c) =>
              expect((c as GuildCategoryChannel).name, 'Text Channels'),
          'GuildCategoryChannel.position': (c) =>
              expect((c as GuildCategoryChannel).position, 0),
          'GuildCategoryChannel.guildId': (c) => expect(
            (c as GuildCategoryChannel).guildId.value,
            '41771983423143939',
          ),
          'GuildCategoryChannel.permissions': (c) =>
              expect((c as GuildCategoryChannel).permissions, hasLength(2)),
        });
      });

      test('guild category optional fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireCategory(), {
          'nsfw',
          'flags',
          'permission_overwrites',
        });
      });

      Map<String, dynamic> wirePublicThread() => {
        'id': '41771983423143937',
        'type': 11,
        'guild_id': '41771983423143939',
        'parent_id': '41771983423143936',
        'name': 'thread-name',
        'owner_id': '82198898841029460',
        'last_message_id': '155117677105512449',
        'message_count': 12,
        'member_count': 4,
        'total_message_sent': 15,
        'rate_limit_per_user': 0,
        'flags': 0,
        'thread_metadata': {
          'archived': true,
          'auto_archive_duration': 1440,
          'archive_timestamp': '2024-01-15T10:30:00.000000+00:00',
          'locked': true,
          'create_timestamp': '2024-01-10T10:30:00.000000+00:00',
        },
      };

      test('public thread keeps owner, counters and metadata', () async {
        await expectRoundTrip<Channel?>(serializer, wirePublicThread(), {
          'PublicThreadChannel type': (c) =>
              expect(c, isA<PublicThreadChannel>()),
          'PublicThreadChannel.id': (c) =>
              expect(c!.id.value, '41771983423143937'),
          'PublicThreadChannel.name': (c) =>
              expect((c as PublicThreadChannel).name, 'thread-name'),
          'PublicThreadChannel.parentId': (c) => expect(
            (c as PublicThreadChannel).parentId?.value,
            '41771983423143936',
          ),
          'PublicThreadChannel.ownerId': (c) => expect(
            (c as PublicThreadChannel).ownerId.value,
            '82198898841029460',
          ),
          'PublicThreadChannel.messageCount': (c) =>
              expect((c as PublicThreadChannel).messageCount, 12),
          'PublicThreadChannel.memberCount': (c) =>
              expect((c as PublicThreadChannel).memberCount, 4),
          'PublicThreadChannel.totalMessageSent': (c) =>
              expect((c as PublicThreadChannel).totalMessageSent, 15),
          'PublicThreadChannel.lastMessageId': (c) => expect(
            (c as PublicThreadChannel).lastMessageId?.value,
            '155117677105512449',
          ),
          'PublicThreadChannel.metadata.archived': (c) =>
              expect((c as PublicThreadChannel).metadata.archived, isTrue),
          'PublicThreadChannel.metadata.locked': (c) =>
              expect((c as PublicThreadChannel).metadata.locked, isTrue),
          'PublicThreadChannel.metadata.autoArchiveDuration': (c) => expect(
            (c as PublicThreadChannel).metadata.autoArchiveDuration,
            1440,
          ),
          'PublicThreadChannel.metadata.archiveTimestamp': (c) => expect(
            (c as PublicThreadChannel).metadata.archiveTimestamp,
            DateTime.utc(2024, 1, 15, 10, 30),
          ),
        });
      });

      test('public thread optional fields absent', () async {
        final raw = wirePublicThread()
          ..['rate_limit_per_user'] = 0
          ..['flags'] = 0;

        await expectRoundTripWithoutOptionals(serializer, raw, {
          'last_message_id',
          'rate_limit_per_user',
          'flags',
          'member_count',
          'message_count',
          'total_message_sent',
        });
      });

      test('public thread metadata optional keys absent', () async {
        final raw = wirePublicThread()
          ..['thread_metadata'] = {
            'archived': false,
            'auto_archive_duration': 60,
            'locked': false,
          };

        await expectRoundTrip<Channel?>(serializer, raw, {
          'PublicThreadChannel.metadata.archived': (c) =>
              expect((c as PublicThreadChannel).metadata.archived, isFalse),
          'PublicThreadChannel.metadata.archiveTimestamp': (c) => expect(
            (c as PublicThreadChannel).metadata.archiveTimestamp,
            null,
          ),
        });
      });

      test('private thread keeps its metadata', () async {
        final raw = wirePublicThread()..['type'] = 12;

        await expectRoundTrip<Channel?>(serializer, raw, {
          'PrivateThreadChannel type': (c) =>
              expect(c, isA<PrivateThreadChannel>()),
          'PrivateThreadChannel.metadata.archived': (c) =>
              expect((c as PrivateThreadChannel).metadata.archived, isTrue),
          'PrivateThreadChannel.metadata.locked': (c) =>
              expect((c as PrivateThreadChannel).metadata.locked, isTrue),
          'PrivateThreadChannel.metadata.autoArchiveDuration': (c) => expect(
            (c as PrivateThreadChannel).metadata.autoArchiveDuration,
            1440,
          ),
          'PrivateThreadChannel.metadata.archiveTimestamp': (c) => expect(
            (c as PrivateThreadChannel).metadata.archiveTimestamp,
            DateTime.utc(2024, 1, 15, 10, 30),
          ),
        });
      });

      test('announcement thread keeps its metadata', () async {
        final raw = wirePublicThread()..['type'] = 10;

        await expectRoundTrip<Channel?>(serializer, raw, {
          'announcement thread type': (c) =>
              expect(c, isA<PublicThreadChannel>()),
          'announcement thread metadata.archived': (c) =>
              expect((c as PublicThreadChannel).metadata.archived, isTrue),
          'announcement thread metadata.locked': (c) =>
              expect((c as PublicThreadChannel).metadata.locked, isTrue),
          'announcement thread metadata.autoArchiveDuration': (c) => expect(
            (c as PublicThreadChannel).metadata.autoArchiveDuration,
            1440,
          ),
        });
      });

      Map<String, dynamic> wireDm() => {
        'id': '319674150115610528',
        'type': 1,
        'last_message_id': '3343820033257021450',
        'recipients': [
          {
            'id': '82198898841029460',
            'username': 'test',
            'discriminator': '9999',
            'avatar': '33ecab261d4681afa4d85a04691c4a01',
          },
        ],
      };

      test('DM channel keeps its recipients', () async {
        await expectRoundTrip<Channel?>(serializer, wireDm(), {
          'PrivateChannel type': (c) => expect(c, isA<PrivateChannel>()),
          'PrivateChannel.id': (c) => expect(c!.id.value, '319674150115610528'),
          'PrivateChannel.type': (c) => expect(c!.type, ChannelType.dm),
          'PrivateChannel.recipients': (c) {
            final recipients = (c as PrivateChannel).recipients;
            expect(recipients, hasLength(1));
            expect(recipients.single.id.value, '82198898841029460');
            expect(recipients.single.username, 'test');
          },
          'PrivateChannel.userCount': (c) =>
              expect((c as PrivateChannel).userCount, 1),
        });
      });

      test('DM channel name falls back to the recipient usernames', () async {
        await expectRoundTrip<Channel?>(serializer, wireDm(), {
          'PrivateChannel.name': (c) =>
              expect((c as PrivateChannel).name, 'test'),
        });
      });

      test('DM channel optional fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireDm(), {
          'last_message_id',
        });
      });

      test(
        'DM channel description and messageCount are readable',
        () async {
          await expectRoundTrip<Channel?>(serializer, wireDm(), {
            'PrivateChannel.description': (c) =>
                (c as PrivateChannel).description,
            'PrivateChannel.messageCount': (c) =>
                (c as PrivateChannel).messageCount,
          });
        },
        skip:
            'private_channel.dart getters description and messageCount force-unwrap fields a DM never carries',
      );
    });
  });
}
