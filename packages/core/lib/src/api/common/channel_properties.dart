import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel_flag.dart';
import 'package:mineral/src/api/common/channel_permission_overwrite.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/helper.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

final class ChannelProperties({
  required final EntityContext _ctx,
  required final Snowflake id,
  required final ChannelType type,
  required final String? name,
  required final String? description,
  required final Snowflake? guildId,
  required final Snowflake? categoryId,
  required final int? position,
  required final bool nsfw,
  required final Snowflake? lastMessageId,
  required final int? bitrate,
  required final int? userLimit,
  required final int? rateLimitPerUser,
  required final List<User> recipients,
  required final String? icon,
  required final String? ownerId,
  required final String? applicationId,
  required final String? lastPinTimestamp,
  required final String? rtcRegion,
  required final int? videoQualityMode,
  required final int? messageCount,
  required final int? memberCount,
  required final int? defaultAutoArchiveDuration,
  required final List<ChannelPermissionOverwrite> permissions,
  required final int? flags,
  required final int? totalMessageSent,
  required final dynamic available,
  required final List<Snowflake> appliedTags,
  required final dynamic defaultReactions,
  required final int? defaultSortOrder,
  required final int? defaultForumLayout,
  required final ThreadsManager threads,
}) {
  /// Exposed so channel subclasses can construct sub-managers
  /// ([ChannelMethods], [MessageManager]) without re-injecting the context.
  EntityContext get ctx => _ctx;

  /// Every field of the channel that is data, compared by
  /// [EntityEquality.hasSameValues].
  List<Object?> get values => [
    id,
    type,
    name,
    description,
    guildId,
    categoryId,
    position,
    nsfw,
    lastMessageId,
    bitrate,
    userLimit,
    rateLimitPerUser,
    recipients.toSet(),
    icon,
    ownerId,
    applicationId,
    lastPinTimestamp,
    rtcRegion,
    videoQualityMode,
    messageCount,
    memberCount,
    defaultAutoArchiveDuration,
    permissions.toSet(),
    flags,
    totalMessageSent,
    available,
    appliedTags.toSet(),
    defaultReactions,
    defaultSortOrder,
    defaultForumLayout,
  ];

  ChannelPartContract get dataStoreChannel => _ctx.datastore.channel;

  /// Decodes the raw [flags] bitfield, empty when Discord sent none.
  List<ChannelFlag> get channelFlags =>
      bitfieldToList(ChannelFlag.values, flags ?? 0);

  /// Whether the bot cannot view the channel and Discord only exposes its
  /// structure.
  bool get isObfuscated => channelFlags.contains(ChannelFlag.obfuscated);
  static Future<ChannelProperties> serializeCache(
    MarshallerContract marshaller,
    EntityContext ctx,
    Map<String, dynamic> element,
  ) async {
    final permissionOverwrites = await Helper.createOrNullAsync(
      field: element['permission_overwrites'],
      fn: () async => Future.wait(
        List.from(element['permission_overwrites'] as Iterable<dynamic>)
            .map(
              (json) async => marshaller.serializers.channelPermissionOverwrite
                  .serialize(json as Map<String, dynamic>),
            )
            .toList(),
      ),
    );

    final recipients = await Helper.createOrNullAsync(
      field: element['recipients'],
      fn: () async => Future.wait(
        List.from(element['recipients'] as Iterable<dynamic>).map((json) async {
          final raw = await marshaller.serializers.user.normalize(
            json as Map<String, dynamic>,
          );
          return marshaller.serializers.user.serialize(raw);
        }).toList(),
      ),
    );

    return ChannelProperties(
      ctx: ctx,
      id: Snowflake.parse(element['id'] as String),
      type: findInEnum(
        ChannelType.values,
        element['type'],
        orElse: ChannelType.unknown,
      ),
      name: element['name'] as String?,
      description: element['description'] as String?,
      guildId: Snowflake.nullable(element['guild_id'] as String?),
      categoryId: Snowflake.nullable(element['parent_id'] as String?),
      position: element['position'] as int?,
      nsfw: element['nsfw'] as bool? ?? false,
      lastMessageId: Snowflake.nullable(element['last_message_id'] as String?),
      bitrate: element['bitrate'] as int?,
      userLimit: element['user_limit'] as int?,
      rateLimitPerUser: element['rate_limit_per_user'] as int?,
      recipients: List.unmodifiable(recipients ?? []),
      icon: element['icon'] as String?,
      ownerId: element['owner_id'] as String?,
      applicationId: element['application_id'] as String?,
      lastPinTimestamp: element['last_pin_timestamp'] as String?,
      rtcRegion: element['rtc_region'] as String?,
      videoQualityMode: element['video_quality_mode'] as int?,
      messageCount: element['message_count'] as int?,
      memberCount: element['member_count'] as int?,
      defaultAutoArchiveDuration:
          element['default_auto_archive_duration'] as int?,
      permissions: List.unmodifiable(permissionOverwrites ?? []),
      flags: element['flags'] as int?,
      totalMessageSent: element['total_message_sent'] as int?,
      available: element['available'],
      appliedTags: List.unmodifiable(
        element['applied_tags'] as List<Snowflake>? ?? [],
      ),
      defaultReactions: element['default_reactions'],
      defaultSortOrder: element['default_sort_order'] as int?,
      defaultForumLayout: element['default_forum_layout'] as int?,
      threads: ThreadsManager(
        Snowflake.nullable(element['guild_id'] as String?),
        Snowflake.nullable(element['id'] as String?),
        ctx: ctx,
      ),
    );
  }
}
