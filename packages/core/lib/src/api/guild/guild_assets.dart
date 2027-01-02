import 'dart:io';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/image_asset.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/managers/emoji_manager.dart';
import 'package:mineral/src/api/guild/managers/sticker_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

final class GuildAsset(
  final Snowflake guildId, {
  required final EntityContext _ctx,
  required final EmojiManager emojis,
  required final StickerManager stickers,
  required final ImageAsset? icon,
  required final ImageAsset? splash,
  required final ImageAsset? banner,
  required final ImageAsset? discoverySplash,
}) {
  DataStoreContract get _datastore => _ctx.datastore;

  /// Set the guild's icon.
  ///
  /// ```dart
  /// await guild.assets.setIcon(File('icon.png'), reason: 'Testing');
  /// ```
  Future<void> setIcon(File icon, {String? reason}) async {
    await _datastore.guild.update(guildId.value, {
      'icon': Image.file(icon).base64,
    }, reason: reason);
  }

  /// Set the guild's banner.
  ///
  /// ```dart
  /// await guild.assets.setBanner(File('banner.png'), reason: 'Testing');
  /// ```
  Future<void> setBanner(File banner, {String? reason}) async {
    await _datastore.guild.update(guildId.value, {
      'banner': Image.file(banner).base64,
    }, reason: reason);
  }

  /// Set the guild's splash.
  ///
  /// ```dart
  /// await guild.assets.setSplash(File('splash.png'), reason: 'Testing');
  /// ```
  Future<void> setSplash(File splash, {String? reason}) async {
    await _datastore.guild.update(guildId.value, {
      'splash': Image.file(splash).base64,
    }, reason: reason);
  }

  /// Set the guild's discovery splash.
  ///
  /// ```dart
  /// await guild.assets.setDiscoverySplash(File('discovery_splash.png'), reason: 'Testing');
  /// ```
  Future<void> setDiscoverySplash(
    File discoverySplash, {
    String? reason,
  }) async {
    await _datastore.guild.update(guildId.value, {
      'discovery_splash': Image.file(discoverySplash).base64,
    }, reason: reason);
  }
}
