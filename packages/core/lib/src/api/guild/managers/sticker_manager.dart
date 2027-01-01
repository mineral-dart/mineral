import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/common/sticker.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class StickerManager(
  final Snowflake _guildId, {
  required final EntityContext _ctx,
}) {
  DataStoreContract get _datastore => _ctx.datastore;

  /// Fetch the guild's stickers.
  /// ```dart
  /// final channels = await guild.assets.stickers.fetch();
  /// ```
  Future<Map<Snowflake, Sticker>> fetch({
    @Deprecated('It has no effect: fetch always asks Discord.')
    bool force = false,
  }) => _datastore.sticker.fetch(_guildId.value, force: force);

  /// Get a sticker by its id, or `null` when it does not exist.
  /// ```dart
  /// final sticker = await guild.assets.stickers.get('1091121140090535956');
  /// ```
  Future<Sticker?> get(Object id, {bool force = false}) =>
      _datastore.sticker.get(_guildId.value, id, force: force).nullIfNotFound();
}
