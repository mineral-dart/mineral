import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';

final class UserPart(super.marshaller, super.dataStore)
    extends BasePart
    implements UserPartContract {
  @override
  Future<User?> get(Object id, {bool force = false}) async {
    final userId = Snowflake.parse(id);
    final String key = marshaller.cacheKey.user(userId.value);

    final cachedUser = await marshaller.cache?.get(key);
    if (!force && cachedUser != null) {
      final user = await marshaller.serializers.user.serialize(cachedUser);

      return user;
    }

    final request = Request.json(endpoint: '/users/${idSegment(userId)}');
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(request)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    final raw = await marshaller.serializers.user.normalize(result);
    final user = await marshaller.serializers.user.serialize(raw);

    return user;
  }
}
