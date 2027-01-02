import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class RolePart(super.marshaller, super.dataStore)
    extends BasePart
    implements RolePartContract {
  @override
  Future<Map<Snowflake, Role>> fetch(
    Object guildId, {
    bool force = false,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/roles',
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);

    final roles = await result.map((element) async {
      final raw = await marshaller.serializers.role.normalize({
        ...element,
        'guild_id': parsedGuildId,
      });

      return marshaller.serializers.role.serialize(raw);
    }).wait;

    return roles.asMap().map((_, value) => MapEntry(value.id, value));
  }

  @override
  Future<Role?> get(Object guildId, Object id, {bool force = false}) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final roleId = Snowflake.parse(id);
    final String key = marshaller.cacheKey.guildRole(
      parsedGuildId.value,
      roleId.value,
    );

    final cachedRole = await marshaller.cache?.get(key);
    if (!force && cachedRole != null) {
      final role = await marshaller.serializers.role.serialize(cachedRole);

      return role;
    }

    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/roles/${idSegment(roleId)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.role.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final channel = await marshaller.serializers.role.serialize(raw);

    return channel;
  }

  @override
  Future<Map<Snowflake, Role>> getMany(
    Object guildId,
    Iterable<Object> ids,
  ) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final wanted = ids.map(Snowflake.parse).toSet().toList();
    if (wanted.isEmpty) {
      return {};
    }

    final cache = marshaller.cache;
    if (cache != null) {
      final raws = await cache.getMany([
        for (final id in wanted)
          marshaller.cacheKey.guildRole(parsedGuildId.value, id.value),
      ]);
      if (raws.every((raw) => raw != null)) {
        final roles = await Future.wait([
          for (final raw in raws)
            Future.value(marshaller.serializers.role.serialize(raw!)),
        ]);
        return {for (final role in roles) role.id: role};
      }
    }

    final roles = await fetch(parsedGuildId.value);
    return {for (final id in wanted) id: ?roles[id]};
  }

  @override
  Future<Permissions> fetchPermissions(Object guildId, Object roleId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final parsedRoleId = Snowflake.parse(roleId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/permissions/role/${idSegment(parsedRoleId)}',
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return Permissions.fromInt(int.parse(result['permissions'] as String));
  }

  @override
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object roleId, {
    bool? implicit,
  }) async {
    final parsedChannelId = Snowflake.parse(channelId);
    final parsedRoleId = Snowflake.parse(roleId);
    final req = Request.json(
      endpoint:
          '/channels/${idSegment(parsedChannelId)}/permissions/role/${idSegment(parsedRoleId)}',
      queryParameters: {if (implicit != null) 'implicit': '$implicit'},
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return Permissions.fromInt(int.parse(result['permissions'] as String));
  }

  @override
  Future<Role> create(
    Object guildId,
    String name,
    List<Permission> permissions,
    Color color,
    bool hoist,
    bool mentionable,
    String? reason, {
    RoleColors? colors,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/roles',
      body: {
        'name': name,
        'permissions': listToBitfield(permissions),
        'color': color.toInt(),
        'hoist': hoist,
        'mentionable': mentionable,
        if (colors != null) 'colors': colors.toJson(),
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.role.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final role = await marshaller.serializers.role.serialize(raw);

    return role;
  }

  @override
  Future<void> add({
    required Object memberId,
    required Object guildId,
    required Object roleId,
    required String? reason,
  }) async {
    final userId = Snowflake.parse(memberId);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(userId)}/roles/${idSegment(roleId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> remove({
    required Object memberId,
    required Object guildId,
    required Object roleId,
    required String? reason,
  }) async {
    final userId = Snowflake.parse(memberId);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(userId)}/roles/${idSegment(roleId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> sync({
    required Object memberId,
    required Object guildId,
    required List<Object> roleIds,
    required String? reason,
  }) async {
    final userId = Snowflake.parse(memberId);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/members/${idSegment(userId)}',
      body: {
        'roles': [for (final id in roleIds) Snowflake.parse(id)],
      },
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.patch<Map<String, dynamic>>(req);
  }

  @override
  Future<Role> update({
    required Object id,
    required Object guildId,
    required Map<String, dynamic> payload,
    required String? reason,
  }) async {
    final roleId = Snowflake.parse(id);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/roles/${idSegment(roleId)}',
      body: payload,
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.role.normalize({
      ...result,
      'guild_id': parsedGuildId,
    });
    final role = await marshaller.serializers.role.serialize(raw);

    return role;
  }

  @override
  Future<void> delete({
    required Object id,
    required Object guildId,
    required String? reason,
  }) async {
    final roleId = Snowflake.parse(id);
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/roles/${idSegment(roleId)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<Map<Snowflake, int>> fetchMemberCounts(Object guildId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/roles/member-counts',
    );
    final result = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    return result.map(
      (key, value) => MapEntry(Snowflake.parse(key), value as int),
    );
  }
}
