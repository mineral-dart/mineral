import 'package:mineral/src/api/common/channel_properties.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';
import 'package:mineral/src/api/guild/channels/public_thread_channel.dart';
import 'package:mineral/src/api/guild/threads/thread_metadata.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/factories/channels/guild_public_thread_channel_factory.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/channel_factory.dart';

final class GuildAnnouncementThreadChannelFactory
    implements ChannelFactoryContract<PublicThreadChannel> {
  final GuildPublicThreadChannelFactory _delegate =
      GuildPublicThreadChannelFactory();

  @override
  ChannelType get type => ChannelType.announcementThread;

  @override
  Future<Map<String, dynamic>> normalize(
    MarshallerContract marshaller,
    Map<String, dynamic> json,
  ) => _delegate.normalize(marshaller, json);

  @override
  Future<PublicThreadChannel> serialize(
    MarshallerContract marshaller,
    EntityContext ctx,
    Map<String, dynamic> json,
  ) async {
    final properties = await ChannelProperties.serializeCache(
      marshaller,
      ctx,
      json,
    );
    final metadata = ThreadMetadata.fromMap(
      json['thread_metadata'] as Map<String, dynamic>? ?? const {},
    );

    return PublicThreadChannel(properties, metadata);
  }

  @override
  Future<Map<String, dynamic>> deserialize(
    MarshallerContract marshaller,
    PublicThreadChannel channel,
  ) => _delegate.deserialize(marshaller, channel);
}
