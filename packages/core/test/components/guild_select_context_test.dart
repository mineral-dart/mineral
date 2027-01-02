import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';

final class _MessagePart implements MessagePartContract {
  final List<({Object channelId, Object id})> requests = [];

  @override
  Future<T?> get<T extends BaseMessage>(
    Object channelId,
    Object id, {
    bool force = false,
    Object? guildId,
  }) async {
    requests.add((channelId: channelId, id: id));
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _DataStore implements DataStoreContract {
  @override
  final _MessagePart message = _MessagePart();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

GuildSelectContext _context(_DataStore dataStore, {Snowflake? channelId}) =>
    GuildSelectContext(
      id: Snowflake.parse('1'),
      applicationId: Snowflake.parse('2'),
      token: 'token',
      version: 1,
      customId: 'menu',
      guildId: Snowflake.parse('300'),
      messageId: Snowflake.parse('500'),
      memberId: Snowflake.parse('400'),
      channelId: channelId,
      ctx: fakeEntityContext(dataStore: dataStore),
    );

void main() {
  group('GuildSelectContext.resolveMessage', () {
    test('looks the message up by channel id, not guild id', () async {
      final dataStore = _DataStore();
      final context = _context(dataStore, channelId: Snowflake.parse('600'));

      await context.resolveMessage();

      expect(dataStore.message.requests, [(channelId: '600', id: '500')]);
    });

    test('returns null without a channel id', () async {
      final dataStore = _DataStore();

      expect(await _context(dataStore).resolveMessage(), isNull);
      expect(dataStore.message.requests, isEmpty);
    });
  });
}
