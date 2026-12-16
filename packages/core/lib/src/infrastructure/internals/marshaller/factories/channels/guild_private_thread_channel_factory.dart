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
  ChannelType get type => ChannelType.guildPrivateThread;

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

    return PrivateThreadChannel(
      ctx: ctx,
      id: properties.id,
      name: properties.name ?? '',
      guildId: properties.guildId!,
      channelId: json['parent_id'] as String? ?? '',
      metadata: metadata,
      lastMessageId: properties.lastMessageId?.value,
      rateLimitPerUser: properties.rateLimitPerUser ?? 0,
      lastPinTimestamp: properties.lastPinTimestamp != null
          ? DateTime.tryParse(properties.lastPinTimestamp!)
          : null,
      messageCount: properties.messageCount ?? 0,
      flags: properties.flags ?? 0,
      ownerId: properties.ownerId ?? '',
      permissions: properties.permissions,
      properties: properties,
    );
  }

  @override
  Future<Map<String, dynamic>> deserialize(
    MarshallerContract marshaller,
    PrivateThreadChannel channel,
  ) async {
    return {
      'id': channel.id.value,
      'type': channel.type.value,
      'last_message_id': channel.lastMessageId,
      'flags': channel.flags,
      'guild_id': channel.guildId.value,
      'name': channel.name,
      'parent_id': channel.channelId,
      'rate_limit_per_user': channel.rateLimitPerUser,
      'owner_id': channel.ownerId,
      'thread_metadata': {
        'archived': channel.metadata.archived,
        'archive_timestamp': channel.metadata.archiveTimestamp
            ?.toIso8601String(),
        'auto_archive_duration': channel.metadata.autoArchiveDuration,
        'locked': channel.metadata.locked,
      },
      'message_count': channel.messageCount,
    };
  }
}
