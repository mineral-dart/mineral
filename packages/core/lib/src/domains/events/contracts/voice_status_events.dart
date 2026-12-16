import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/domains/events/types/base_listenable_event.dart';

typedef VoiceChannelStatusUpdateArgs = ({
  Guild guild,
  GuildVoiceChannel channel,
  String? status,
});

abstract class VoiceChannelStatusUpdateEvent extends BaseListenableEvent {
  @override
  Event get event => Event.voiceChannelStatusUpdate;

  @override
  Function get handler =>
      (VoiceChannelStatusUpdateArgs p) => handle(p.guild, p.channel, p.status);

  FutureOr<void> handle(Guild guild, GuildVoiceChannel channel, String? status);
}

typedef VoiceChannelStartTimeUpdateArgs = ({
  Guild guild,
  GuildVoiceChannel channel,
  DateTime? startTime,
});

abstract class VoiceChannelStartTimeUpdateEvent extends BaseListenableEvent {
  @override
  Event get event => Event.voiceChannelStartTimeUpdate;

  @override
  Function get handler =>
      (VoiceChannelStartTimeUpdateArgs p) =>
          handle(p.guild, p.channel, p.startTime);

  FutureOr<void> handle(
    Guild guild,
    GuildVoiceChannel channel,
    DateTime? startTime,
  );
}

typedef GuildChannelInfoArgs = ({Guild guild, List<ChannelInfo> channels});

abstract class GuildChannelInfoEvent extends BaseListenableEvent {
  @override
  Event get event => Event.guildChannelInfo;

  @override
  Function get handler =>
      (GuildChannelInfoArgs p) => handle(p.guild, p.channels);

  FutureOr<void> handle(Guild guild, List<ChannelInfo> channels);
}
