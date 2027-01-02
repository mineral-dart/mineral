import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/rules_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('RulesPart', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;
    late RulesPart rules;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
      final iocResult = createTestIoc(dataStore: dataStore);
      restoreIoc = iocResult.restore;
      rules = RulesPart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    test('create sends the metadata each action needs', () async {
      http.respond = (request) => {
        'id': '333',
        'guild_id': '222',
        'name': 'No spam',
        'creator_id': '444',
        'event_type': 1,
        'trigger_type': 3,
        'trigger_metadata': <String, dynamic>{},
        'actions': <dynamic>[],
        'enabled': true,
        'exempt_roles': <dynamic>[],
        'exempt_channels': <dynamic>[],
      };

      await rules.create(
        guildId: '222',
        name: 'No spam',
        eventType: .messageSend,
        triggerType: .spam,
        actions: [
          Action(type: .blockMessage),
          Action(
            type: .blockMessage,
            metadata: ActionMetadata(customMessage: 'No spam here'),
          ),
          Action(
            type: .sendAlertMessage,
            metadata: ActionMetadata(channelId: Snowflake('555')),
          ),
          Action(type: .timeout, metadata: ActionMetadata(duration: 60)),
        ],
      );

      final body = http.requests.single.body;
      expect((jsonDecode(jsonEncode(body)) as Map)['actions'], [
        {'type': 1},
        {
          'type': 1,
          'metadata': {'custom_message': 'No spam here'},
        },
        {
          'type': 2,
          'metadata': {'channel_id': '555'},
        },
        {
          'type': 3,
          'metadata': {'duration_seconds': 60},
        },
      ]);
    });

    test('a metadata is read back with only what Discord sent', () {
      final metadata = ActionMetadata.fromJson({'duration_seconds': 60});

      expect(metadata.duration, 60);
      expect(metadata.channelId, isNull);
      expect(metadata.customMessage, isNull);
    });

    group('delete', () {
      test(
        'sends DELETE to /guilds/:guildId/auto-moderation/rules/:ruleId',
        () async {
          await rules.delete('222', '333');

          expect(http.calls, hasLength(1));
          expect(http.calls.single.method, equals('DELETE'));
          expect(
            http.calls.single.path,
            equals('/guilds/222/auto-moderation/rules/333'),
          );
        },
      );
    });
  });
}
