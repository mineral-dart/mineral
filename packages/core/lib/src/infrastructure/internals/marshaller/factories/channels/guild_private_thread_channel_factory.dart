import 'package:mineral/src/api/common/channel_properties.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';
import 'package:mineral/src/api/guild/channels/private_thread_channel.dart';
import 'package:mineral/src/api/guild/threads/thread_metadata.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/factories/channels/guild_public_thread_channel_factory.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/channel_factory.dart';

final class GuildPrivateThreadChannelFactory
    implements ChannelFactoryContract<PrivateThreadChannel> {
  final GuildPublicThreadChannelFactory _delegate =
      GuildPublicThreadChannelFactory();

  @override
  ChannelType get type => .guildPrivateThread;

  @override
  Future<Map<String, dynamic>> normalize(
    MarshallerContract marshaller,
    Map<String, dynamic> json,
  ) => _delegate.normalize(marshaller, json);

  @override
  Future<PrivateThreadChannel> serialize(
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

    return PrivateThreadChannel(properties, metadata);
  }

  @override
  Future<Map<String, dynamic>> deserialize(
    MarshallerContract marshaller,
    PrivateThreadChannel channel,
  ) async => _delegate.deserializeThread(channel);
}
