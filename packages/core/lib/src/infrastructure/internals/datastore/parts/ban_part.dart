import 'package:collection/collection.dart';
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class BanPart(super.marshaller, super.dataStore)
    extends BasePart
    implements BanPartContract {
  static const _bulkSize = 200;

  @override
  Future<Map<Snowflake, GuildBan>> fetch(
    Object guildId, {
    int? limit,
    Object? before,
    Object? after,
  }) async {
    final req = Request.json(
      endpoint: '/guilds/${idSegment(guildId)}/bans',
      queryParameters: {
        if (limit != null) 'limit': '$limit',
        if (before != null) 'before': '$before',
        if (after != null) 'after': '$after',
      },
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);
    final bans = await result.map(_serialize).wait;

    return {for (final ban in bans) ban.user.id: ban};
  }

  @override
  Future<GuildBan?> get(Object guildId, Object userId) async {
    final req = Request.json(
      endpoint: '/guilds/${idSegment(guildId)}/bans/${idSegment(userId)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    return result == null ? null : _serialize(result);
  }

  @override
  Future<void> remove(Object guildId, Object userId, {String? reason}) async {
    final req = Request.json(
      endpoint: '/guilds/${idSegment(guildId)}/bans/${idSegment(userId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );
    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<BulkBanResult> addAll(
    Object guildId,
    Iterable<Object> userIds, {
    Duration? deleteSince,
    String? reason,
  }) async {
    final endpoint = '/guilds/${idSegment(guildId)}/bulk-ban';
    final banned = <Snowflake>[];
    final failed = <Snowflake>[];

    for (final ids in userIds.map(Snowflake.parse).toSet().slices(_bulkSize)) {
      final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
        Request.json(
          endpoint: endpoint,
          body: {
            'user_ids': [for (final id in ids) idSegment(id)],
            if (deleteSince != null)
              'delete_message_seconds': deleteSince.inSeconds,
          },
          headers: {DiscordHeader.auditLogReason(reason)},
        ),
      );
      banned.addAll(_ids(result['banned_users']));
      failed.addAll(_ids(result['failed_users']));
    }

    return BulkBanResult(banned: banned, failed: failed);
  }

  Iterable<Snowflake> _ids(Object? raw) => [
    if (raw is Iterable) ...raw.map(Snowflake.parse),
  ];

  Future<GuildBan> _serialize(Map<String, dynamic> json) async {
    final serializer = marshaller.serializers.user;
    return GuildBan(
      user: await serializer.serialize(
        serializer.convert(json['user'] as Map<String, dynamic>),
      ),
      reason: json['reason'] as String?,
    );
  }
}
