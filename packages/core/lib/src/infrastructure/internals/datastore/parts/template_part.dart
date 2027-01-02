import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/base_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';

final class TemplatePart(super.marshaller, super.dataStore)
    extends BasePart
    implements TemplatePartContract {
  @override
  Future<Map<String, GuildTemplate>> fetchForServer(Object guildId) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/templates',
    );
    final result = await dataStore.requestBucket
        .get<List<Map<String, dynamic>>>(req);
    final templates = result.map(GuildTemplate.fromJson).toList();
    return {for (final t in templates) t.code: t};
  }

  @override
  Future<GuildTemplate?> getByCode(String code) async {
    final req = Request.json(
      endpoint: '/guilds/templates/${textSegment(code)}',
    );
    final result = await dataStore.requestBucket
        .get<Map<String, dynamic>>(req)
        .nullIfNotFound();
    if (result == null) {
      return null;
    }

    return GuildTemplate.fromJson(result);
  }

  @override
  Future<GuildTemplate> create(
    Object guildId, {
    required String name,
    String? description,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final body = <String, dynamic>{'name': name, 'description': ?description};
    final req = Request.json(
      endpoint: '/guilds/${idSegment(parsedGuildId)}/templates',
      body: body,
    );
    final result = await dataStore.requestBucket.post<Map<String, dynamic>>(
      req,
    );
    return GuildTemplate.fromJson(result);
  }

  @override
  Future<GuildTemplate> sync(Object guildId, String code) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/templates/${textSegment(code)}',
    );
    final result = await dataStore.requestBucket.put<Map<String, dynamic>>(req);
    return GuildTemplate.fromJson(result);
  }

  @override
  Future<GuildTemplate> update(
    Object guildId,
    String code, {
    String? name,
    String? description,
  }) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final body = <String, dynamic>{'name': ?name, 'description': ?description};
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/templates/${textSegment(code)}',
      body: body,
    );
    final result = await dataStore.requestBucket.patch<Map<String, dynamic>>(
      req,
    );
    return GuildTemplate.fromJson(result);
  }

  @override
  Future<GuildTemplate> delete(Object guildId, String code) async {
    final parsedGuildId = Snowflake.parse(guildId);
    final req = Request.json(
      endpoint:
          '/guilds/${idSegment(parsedGuildId)}/templates/${textSegment(code)}',
    );
    final result = await dataStore.requestBucket.delete<Map<String, dynamic>>(
      req,
    );
    return GuildTemplate.fromJson(result);
  }
}
