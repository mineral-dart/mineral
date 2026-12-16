import 'package:mineral/src/api/common/channel_properties.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';
import 'package:mineral/src/api/guild/channels/guild_text_channel.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/types/channel_factory.dart';

final class GuildTextChannelFactory
    implements ChannelFactoryContract<GuildTextChannel> {
  @override
  ChannelType get type => ChannelType.guildText;

  @override
  Future<Map<String, dynamic>> normalize(
    MarshallerContract marshaller,
    Map<String, dynamic> json,
  ) async {
    final payload = {
      'id': json['id'],
      'type': json['type'],
      'position': json['position'],
      'name': json['name'],
      'description': json['topic'],
      'nsfw': json['nsfw'],
      'last_message_id': json['last_message_id'],
      'rate_limit_per_user': json['rate_limit_per_user'],
      'default_auto_archive_duration': json['default_auto_archive_duration'],
      'guild_id': json['guild_id'],
      'parent_id': json['parent_id'],
      'permission_overwrites': json['permission_overwrites'],
      'flags': json['flags'],
    };

    final cacheKey = marshaller.cacheKey.channel(json['id'] as String);
    await marshaller.cache?.put(cacheKey, payload);

    return payload;
  }

  @override
  Future<GuildTextChannel> serialize(
    MarshallerContract marshaller,
    EntityContext ctx,
    Map<String, dynamic> json,
  ) async {
    final properties = await ChannelProperties.serializeCache(
      marshaller,
      ctx,
      json,
    );
    return GuildTextChannel(properties);
  }

  @override
  Future<Map<String, dynamic>> deserialize(
    MarshallerContract marshaller,
    GuildTextChannel channel,
  ) async {
    final permissions = await Future.wait(
      channel.permissions.map(
        (element) async => marshaller.serializers.channelPermissionOverwrite
            .deserialize(element),
      ),
    );

    return {
      'id': channel.id.value,
      'type': channel.type.value,
      'name': channel.name,
      'position': channel.position,
      'guild_id': channel.guildId,
      'topic': channel.description,
      'permission_overwrites': permissions,
      'parent_id': channel.categoryId,
      'flags': channel.properties.flags,
    };
  }
}
