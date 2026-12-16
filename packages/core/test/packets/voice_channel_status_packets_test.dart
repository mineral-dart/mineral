import 'package:mineral/api.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/channel_info_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_channel_start_time_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/voice_channel_status_update_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/mocks.dart';
import 'helpers/packet_test_helpers.dart';

const _guildId = '613425648685547541';
const _channelId = '234567890123456789';
const _otherChannelId = '234567890123456790';

GuildVoiceChannel _buildVoiceChannel(EntityContext ctx) => GuildVoiceChannel(
  ChannelProperties(
    ctx: ctx,
    id: Snowflake.parse(_channelId),
    type: ChannelType.guildVoice,
    name: 'general-voice',
    description: null,
    guildId: Snowflake.parse(_guildId),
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
    threads: ThreadsManager(
      Snowflake.parse(_guildId),
      Snowflake.parse(_channelId),
      ctx: ctx,
    ),
  ),
);

final class _Dispatched {
  Event? event;
  Object? payload;
  int count = 0;

  void call<T extends Object>({
    required Event event,
    required T payload,
    bool Function(String?)? constraint,
  }) {
    this.event = event;
    this.payload = payload;
    count++;
  }
}

MockDataStore _ds({bool withChannel = true}) {
  final ds = MockDataStore();
  final ctx = buildCtx(dataStore: ds, wss: FakeWebsocketOrchestrator());
  when(
    () => ds.guild,
  ).thenReturn(FakeGuildPart(buildMinimalGuild(_guildId, ctx)));
  when(
    () => ds.channel,
  ).thenReturn(FakeChannelPart(withChannel ? _buildVoiceChannel(ctx) : null));
  return ds;
}

ShardMessage<dynamic> _message(String type, Map<String, dynamic> payload) =>
    ShardMessage(
      type: type,
      opCode: OpCode.dispatch,
      sequence: 1,
      payload: payload,
    );

void main() {
  group('VoiceChannelStatusUpdatePacket', () {
    late FakeLogger logger;

    setUp(() => logger = FakeLogger());

    VoiceChannelStatusUpdatePacket build({bool withChannel = true}) =>
        VoiceChannelStatusUpdatePacket(
          dataStore: _ds(withChannel: withChannel),
          logger: logger,
        );

    test('packetType is voiceChannelStatusUpdate', () {
      expect(build().packetType, equals(PacketType.voiceChannelStatusUpdate));
      expect(build().packetType.name, equals('VOICE_CHANNEL_STATUS_UPDATE'));
    });

    test('dispatches guild, channel and status', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_STATUS_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'status': 'Movie night',
        }),
        d.call,
      );

      expect(d.event, equals(Event.voiceChannelStatusUpdate));
      final args = d.payload as VoiceChannelStatusUpdateArgs;
      expect(args.guild, isA<Guild>());
      expect(args.channel, isA<GuildVoiceChannel>());
      expect(args.status, equals('Movie night'));
    });

    test('null status is dispatched as null', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_STATUS_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'status': null,
        }),
        d.call,
      );

      expect((d.payload as VoiceChannelStatusUpdateArgs).status, isNull);
    });

    test('unresolvable channel warns and does not dispatch', () async {
      final d = _Dispatched();

      await build(withChannel: false).listen(
        _message('VOICE_CHANNEL_STATUS_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'status': 'x',
        }),
        d.call,
      );

      expect(d.count, equals(0));
      expect(logger.warnings, isNotEmpty);
    });

    test('malformed payload warns and does not throw', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_STATUS_UPDATE', {'status': 'x'}),
        d.call,
      );

      expect(d.count, equals(0));
      expect(logger.warnings, isNotEmpty);
    });
  });

  group('VoiceChannelStartTimeUpdatePacket', () {
    late FakeLogger logger;

    setUp(() => logger = FakeLogger());

    VoiceChannelStartTimeUpdatePacket build({bool withChannel = true}) =>
        VoiceChannelStartTimeUpdatePacket(
          dataStore: _ds(withChannel: withChannel),
          logger: logger,
        );

    test('packetType is voiceChannelStartTimeUpdate', () {
      expect(
        build().packetType,
        equals(PacketType.voiceChannelStartTimeUpdate),
      );
      expect(
        build().packetType.name,
        equals('VOICE_CHANNEL_START_TIME_UPDATE'),
      );
    });

    test('converts the unix seconds to a UTC DateTime', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_START_TIME_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'voice_start_time': 1700000000,
        }),
        d.call,
      );

      expect(d.event, equals(Event.voiceChannelStartTimeUpdate));
      final args = d.payload as VoiceChannelStartTimeUpdateArgs;
      expect(args.channel, isA<GuildVoiceChannel>());
      expect(
        args.startTime,
        equals(DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true)),
      );
    });

    test('null voice_start_time dispatches null', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_START_TIME_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'voice_start_time': null,
        }),
        d.call,
      );

      expect((d.payload as VoiceChannelStartTimeUpdateArgs).startTime, isNull);
    });

    test('absent voice_start_time dispatches null', () async {
      final d = _Dispatched();

      await build().listen(
        _message('VOICE_CHANNEL_START_TIME_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
        }),
        d.call,
      );

      expect(d.count, equals(1));
      expect((d.payload as VoiceChannelStartTimeUpdateArgs).startTime, isNull);
    });

    test('unresolvable channel warns and does not dispatch', () async {
      final d = _Dispatched();

      await build(withChannel: false).listen(
        _message('VOICE_CHANNEL_START_TIME_UPDATE', {
          'id': _channelId,
          'guild_id': _guildId,
          'voice_start_time': 1,
        }),
        d.call,
      );

      expect(d.count, equals(0));
      expect(logger.warnings, isNotEmpty);
    });
  });

  group('ChannelInfoPacket', () {
    late FakeLogger logger;

    setUp(() => logger = FakeLogger());

    ChannelInfoPacket build() =>
        ChannelInfoPacket(dataStore: _ds(), logger: logger);

    test('packetType is channelInfo', () {
      expect(build().packetType, equals(PacketType.channelInfo));
      expect(build().packetType.name, equals('CHANNEL_INFO'));
    });

    test('maps every channel entry', () async {
      final d = _Dispatched();

      await build().listen(
        _message('CHANNEL_INFO', {
          'guild_id': _guildId,
          'channels': [
            {
              'id': _channelId,
              'status': 'Live',
              'voice_start_time': 1700000000,
            },
            {'id': _otherChannelId, 'status': null, 'voice_start_time': null},
          ],
        }),
        d.call,
      );

      expect(d.event, equals(Event.guildChannelInfo));
      final args = d.payload as GuildChannelInfoArgs;
      expect(args.guild, isA<Guild>());
      expect(args.channels, hasLength(2));
      expect(args.channels[0], isA<ChannelInfo>());
      expect(args.channels[0].channelId, equals(Snowflake.parse(_channelId)));
      expect(args.channels[0].status, equals('Live'));
      expect(
        args.channels[0].voiceStartTime,
        equals(DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true)),
      );
      expect(args.channels[1].status, isNull);
      expect(args.channels[1].voiceStartTime, isNull);
    });

    test('optional fields may be absent', () async {
      final d = _Dispatched();

      await build().listen(
        _message('CHANNEL_INFO', {
          'guild_id': _guildId,
          'channels': [
            {'id': _channelId},
          ],
        }),
        d.call,
      );

      final args = d.payload as GuildChannelInfoArgs;
      expect(args.channels.single.status, isNull);
      expect(args.channels.single.voiceStartTime, isNull);
    });

    test('empty channel list still dispatches', () async {
      final d = _Dispatched();

      await build().listen(
        _message('CHANNEL_INFO', {'guild_id': _guildId, 'channels': []}),
        d.call,
      );

      expect((d.payload as GuildChannelInfoArgs).channels, isEmpty);
    });

    test('malformed payload warns and does not throw', () async {
      final d = _Dispatched();

      await build().listen(_message('CHANNEL_INFO', {'channels': []}), d.call);

      expect(d.count, equals(0));
      expect(logger.warnings, isNotEmpty);
    });
  });
}
