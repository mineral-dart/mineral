import 'package:http/http.dart' show MultipartFile;
import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/domains/services/http/replayable_multipart_file.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:mineral/src/infrastructure/internals/http/discord_header.dart';

final class InvitePart(super.marshaller, super.dataStore)
    extends BasePart
    implements InvitePartContract {
  @override
  Future<Invite?> get(String code, {bool force = false}) async {
    final String key = marshaller.cacheKey.invite(code);

    final cachedInvite = await marshaller.cache?.get(key);
    if (!force && cachedInvite != null) {
      final invite = await marshaller.serializers.invite.serialize(
        cachedInvite,
      );

      return invite;
    }

    final req = Request.json(endpoint: '/invites/${textSegment(code)}');
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.invite.normalize(result);
    final invite = await marshaller.serializers.invite.serialize(raw);

    return invite;
  }

  @override
  Future<InviteMetadata?> getExtrasMetadata(
    String code, {
    bool force = false,
  }) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}',
      queryParameters: {'with_counts': 'true', 'with_expiration': 'true'},
    );

    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final metadata = InviteMetadata(
      approximateMemberCount: result['approximate_member_count'] as int,
      approximatePresenceCount: result['approximate_presence_count'] as int,
    );

    return metadata;
  }

  @override
  Future<Invite> create({
    required Object channelId,
    Duration? maxAge,
    int? maxUses,
    bool? temporary,
    bool? unique,
    InviteTargetType? targetType,
    Object? targetUserId,
    Object? targetApplicationId,
    List<Object>? roleIds,
    List<Object>? targetUserIds,
    String? reason,
  }) async {
    final body = <String, dynamic>{
      if (maxAge != null) 'max_age': maxAge.inSeconds,
      'max_uses': ?maxUses,
      'temporary': ?temporary,
      'unique': ?unique,
      if (targetType != null) 'target_type': targetType.value,
      if (targetUserId != null) 'target_user_id': targetUserId.toString(),
      if (targetApplicationId != null)
        'target_application_id': targetApplicationId.toString(),
      if (roleIds != null)
        'role_ids': roleIds.map((e) => e.toString()).toList(),
      if (targetUserIds != null)
        'target_user_ids': targetUserIds.map((e) => e.toString()).toList(),
    };

    final req = Request.json(
      endpoint: '/channels/${idSegment(channelId)}/invites',
      body: body,
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );

    final raw = await marshaller.serializers.invite.normalize(result);
    return marshaller.serializers.invite.serialize(raw);
  }

  @override
  Future<void> delete(String code, {String? reason}) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}',
      headers: {DiscordHeader.auditLogReason(reason)},
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<List<Snowflake>> fetchTargetUsers(String code) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}/target-users',
    );
    final body = await dataStore.requestBucket.get<Object>(req);
    final csv = body is String ? body : '';

    return csv
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && line != 'user_id')
        .map(Snowflake.parse)
        .toList();
  }

  @override
  Future<void> updateTargetUsers(String code, List<Object> userIds) async {
    final csv = ['user_id', ...userIds.map((e) => e.toString())].join('\n');
    final req = Request.formData(
      endpoint: '/invites/${textSegment(code)}/target-users',
      body: {},
      files: [
        ReplayableMultipartFile(
          () => MultipartFile.fromString(
            'target_users_file',
            '$csv\n',
            filename: 'target_users.csv',
          ),
        ),
      ],
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> addTargetUser(String code, Object userId) async {
    final req = Request.json(
      endpoint:
          '/invites/${textSegment(code)}/target-users/${idSegment(userId)}',
    );

    await dataStore.requestBucket.put<Map<String, dynamic>>(req);
  }

  @override
  Future<void> removeTargetUser(String code, Object userId) async {
    final req = Request.json(
      endpoint:
          '/invites/${textSegment(code)}/target-users/${idSegment(userId)}',
    );

    await dataStore.requestBucket.delete<Map<String, dynamic>>(req);
  }

  @override
  Future<void> bulkAddTargetUsers(String code, List<Object> userIds) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}/target-users/bulk-add',
      body: {'user_ids': userIds.map((e) => e.toString()).toList()},
    );

    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<void> bulkRemoveTargetUsers(String code, List<Object> userIds) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}/target-users/bulk-delete',
      body: {'user_ids': userIds.map((e) => e.toString()).toList()},
    );

    await dataStore.requestBucket.post<Map<String, dynamic>>(req);
  }

  @override
  Future<InviteTargetUsersJobStatus> fetchTargetUsersJobStatus(
    String code,
  ) async {
    final req = Request.json(
      endpoint: '/invites/${textSegment(code)}/target-users/job-status',
    );
    final body = await dataStore.requestBucket.get<Map<String, dynamic>>(req);

    final createdAt = body['created_at'] as String?;
    final completedAt = body['completed_at'] as String?;

    return InviteTargetUsersJobStatus(
      status: InviteTargetUsersJobState.of(body['status'] as int? ?? 0),
      totalUsers: body['total_users'] as int? ?? 0,
      processedUsers: body['processed_users'] as int? ?? 0,
      createdAt: createdAt == null ? null : DateTime.parse(createdAt),
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
      errorMessage: body['error_message'] as String?,
    );
  }
}
