import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/events/contracts/voice_status_events.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelInfoPacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.channelInfo;

  @override
  Set<Event> get events => const {Event.guildChannelInfo};

  final DataStoreContract _dataStore;
  final LoggerContract _logger;

  ChannelInfoPacket({
    required DataStoreContract dataStore,
    required LoggerContract logger,
  }) : _dataStore = dataStore,
       _logger = logger;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final guildId = payload['guild_id'];
    final rawChannels = payload['channels'];

    if (guildId is! String || rawChannels is! List) {
      _logger.warn('Malformed CHANNEL_INFO payload, ignored');
      return;
    }

    final Guild guild;
    final List<ChannelInfo> channels;
    try {
      guild = await _dataStore.guild.get(guildId, false);
      channels = rawChannels.cast<Map<String, dynamic>>().map((raw) {
        final seconds = raw['voice_start_time'] as int?;
        return ChannelInfo(
          channelId: Snowflake.parse(raw['id']),
          status: raw['status'] as String?,
          voiceStartTime: seconds == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  seconds * 1000,
                  isUtc: true,
                ),
        );
      }).toList();
    } on Object catch (error) {
      _logger.warn('CHANNEL_INFO could not be resolved: $error');
      return;
    }

    dispatch<GuildChannelInfoArgs>(
      event: Event.guildChannelInfo,
      payload: (guild: guild, channels: channels),
    );
  }
}
