import 'package:mineral/src/api/common/channel_methods.dart';
import 'package:mineral/src/api/common/channel_properties.dart';
import 'package:mineral/src/api/guild/channels/guild_channel.dart';
import 'package:mineral/src/api/guild/enums/forum_layout_types.dart';
import 'package:mineral/src/api/guild/enums/sort_order_forum.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';

final class GuildForumChannel(
  @override final ChannelProperties properties, {
  required final SortOrderType? sortOrder,
  required final ForumLayoutType? layoutType,
}) extends GuildChannel with GuildChannelEdits<GuildForumChannel> {
  @override
  List<Object?> get values => [...super.values, sortOrder, layoutType];

  @override
  late final ChannelMethods methods;

  String? get description => properties.description;

  ThreadsManager get threads => properties.threads;

  this {
    methods = ChannelMethods(
      properties.guildId!,
      properties.id,
      ctx: properties.ctx,
    );
  }
}
