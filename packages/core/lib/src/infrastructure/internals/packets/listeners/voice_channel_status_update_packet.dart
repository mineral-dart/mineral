import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/events/contracts/voice_status_events.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class VoiceChannelStatusUpdatePacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.voiceChannelStatusUpdate;

  @override
  Set<Event> get events => const {Event.voiceChannelStatusUpdate};

  final DataStoreContract _dataStore;
  final LoggerContract _logger;

  VoiceChannelStatusUpdatePacket({
    required DataStoreContract dataStore,
    required LoggerContract logger,
  }) : _dataStore = dataStore,
       _logger = logger;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final guildId = payload['guild_id'];
    final channelId = payload['id'];

    if (guildId is! String || channelId is! String) {
      _logger.warn('Malformed VOICE_CHANNEL_STATUS_UPDATE payload, ignored');
      return;
    }

    final Guild guild;
    final GuildVoiceChannel? channel;
    try {
      guild = await _dataStore.guild.get(guildId, false);
      channel = await _dataStore.channel.get<GuildVoiceChannel>(
        channelId,
        false,
      );
    } on Exception catch (error) {
      _logger.warn('VOICE_CHANNEL_STATUS_UPDATE lookup failed: $error');
      return;
    }

    if (channel == null) {
      _logger.warn(
        'VOICE_CHANNEL_STATUS_UPDATE: voice channel $channelId not found',
      );
      return;
    }

    dispatch<VoiceChannelStatusUpdateArgs>(
      event: Event.voiceChannelStatusUpdate,
      payload: (
        guild: guild,
        channel: channel,
        status: payload['status'] as String?,
      ),
    );
  }
}
