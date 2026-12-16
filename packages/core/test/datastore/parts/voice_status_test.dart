import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/channel_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/ioc_test_helper.dart';
import '../../packets/helpers/packet_test_helpers.dart';

const _guildId = '123456789012345678';
const _channelId = '234567890123456789';

final class _RecordingChannelPart implements ChannelPartContract {
  final List<({Object id, String? status, String? reason})> calls = [];

  @override
  Future<void> setVoiceStatus(
    Object id,
    String? status, {
    String? reason,
  }) async {
    calls.add((id: id, status: status, reason: reason));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

GuildVoiceChannel _voiceChannel(ChannelPartContract part) {
  final ctx = buildCtx(dataStore: buildMockDs(channel: part));
  return GuildVoiceChannel(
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
}

void main() {
  test('Permission.setVoiceChannelStatus is bit 48', () {
    expect(Permission.setVoiceChannelStatus.value, 1 << 48);
  });

  group('ChannelPart.setVoiceStatus', () {
    late FakeHttpClient http;
    late ChannelPart channel;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      final dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
      channel = ChannelPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    test('sends PUT /channels/:id/voice-status with the status', () async {
      await channel.setVoiceStatus('123', 'Movie night');

      expect(http.calls, hasLength(1));
      expect(http.calls.single.method, equals('PUT'));
      expect(http.calls.single.path, endsWith('/channels/123/voice-status'));
      expect(http.requests.single.body, equals({'status': 'Movie night'}));
    });

    test('sends a null status to clear it', () async {
      await channel.setVoiceStatus('123', null);

      expect(http.requests.single.body, equals({'status': null}));
    });

    test('forwards the audit log reason header', () async {
      await channel.setVoiceStatus('123', 'x', reason: 'because');

      final header = http.requests.single.headers.firstWhere(
        (h) => h.key == 'X-Audit-Log-Reason',
      );
      expect(header.value, equals('because'));
    });

    test('accepts exactly 500 characters', () async {
      await channel.setVoiceStatus('123', 'a' * 500);

      expect(http.calls, hasLength(1));
    });

    test('rejects more than 500 characters before any request', () {
      expect(
        channel.setVoiceStatus('123', 'a' * 501),
        throwsA(isA<ArgumentError>()),
      );
      expect(http.calls, isEmpty);
    });
  });

  group('GuildVoiceChannel.setStatus', () {
    test('delegates to the datastore with id, status and reason', () async {
      final part = _RecordingChannelPart();

      await _voiceChannel(part).setStatus('Live', reason: 'r');

      expect(part.calls, hasLength(1));
      expect(part.calls.single.id, equals(_channelId));
      expect(part.calls.single.status, equals('Live'));
      expect(part.calls.single.reason, equals('r'));
    });

    test('null status is forwarded', () async {
      final part = _RecordingChannelPart();

      await _voiceChannel(part).setStatus(null);

      expect(part.calls.single.status, isNull);
    });
  });
}
