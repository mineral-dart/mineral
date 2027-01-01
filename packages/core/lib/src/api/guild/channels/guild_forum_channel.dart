import 'package:mineral/src/api/common/channel_methods.dart';
import 'package:mineral/src/api/common/channel_properties.dart';
import 'package:mineral/src/api/guild/channels/guild_category_channel.dart';
import 'package:mineral/src/api/guild/channels/guild_channel.dart';
import 'package:mineral/src/api/guild/enums/forum_layout_types.dart';
import 'package:mineral/src/api/guild/enums/sort_order_forum.dart';
import 'package:mineral/src/api/guild/managers/threads_manager.dart';

final class GuildForumChannel(
  @override final ChannelProperties properties, {
  required final SortOrderType? sortOrder,
  required final ForumLayoutType? layoutType,
}) extends GuildChannel {
  @override
  late final ChannelMethods methods;

  String? get description => properties.description;

  ThreadsManager get threads => properties.threads;

  /// Always `null` unless set manually; the parent is not attached on build.
  ///
  /// Use [resolveCategory] to fetch it from [categoryId].
  @Deprecated('Use resolveCategory() instead.')
  GuildCategoryChannel? category;

  this {
    methods = ChannelMethods(
      properties.guildId!,
      properties.id,
      ctx: properties.ctx,
    );
  }
}
