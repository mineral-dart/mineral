import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/moderation/auto_moderation_rule.dart';
import 'package:mineral/src/api/guild/moderation/enums/action_type.dart';
import 'package:mineral/src/api/guild/moderation/enums/auto_moderation_event_type.dart';
import 'package:mineral/src/api/guild/moderation/enums/keyword_preset_type.dart';
import 'package:mineral/src/api/guild/moderation/enums/trigger_type.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/cache_key.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/rule_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('RuleSerializer', () {
    late RuleSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = RuleSerializer(FakeMarshaller(cache: cache));
    });

    Map<String, dynamic> normalizedPayload() => {
      'id': '100200300',
      'guildId': '987654321',
      'name': 'No Profanity',
      'creatorId': '444555666',
      'eventType': 1,
      'triggerType': 1,
      'triggerMetadata': {
        'keyword_filter': ['badword'],
        'regex_patterns': <String>[],
        'presets': <int>[],
        'allow_list': <String>[],
        'mention_total_limit': null,
        'mention_raid_protection_enabled': null,
      },
      'actions': [
        {'type': 1},
      ],
      'enabled': true,
      'exemptRoles': ['111222333'],
      'exemptChannels': ['444555666'],
    };

    Map<String, dynamic> rawDiscordPayload() => {
      'id': '100200300',
      'guild_id': '987654321',
      'name': 'No Profanity',
      'creator_id': '444555666',
      'event_type': 1,
      'trigger_type': 1,
      'trigger_metadata': {
        'keyword_filter': ['badword'],
        'regex_patterns': <String>[],
        'presets': <int>[],
        'allow_list': <String>[],
        'mention_total_limit': null,
        'mention_raid_protection_enabled': null,
      },
      'actions': [
        {'type': 1},
      ],
      'enabled': true,
      'exempt_roles': ['111222333'],
      'exempt_channels': ['444555666'],
    };

    group('serialize()', () {
      test('maps all fields correctly', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule, isA<AutoModerationRule>());
        expect(rule.id, equals(Snowflake('100200300')));
        expect(rule.guildId, equals(Snowflake('987654321')));
        expect(rule.name, equals('No Profanity'));
        expect(rule.creatorId, equals(Snowflake('444555666')));
        expect(rule.enabled, isTrue);
      });

      test('resolves AutoModerationEventType', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.eventTypes, equals(AutoModerationEventType.messageSend));
      });

      test('resolves TriggerType', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.triggerTypes, equals(TriggerType.keyword));
      });

      test('parses TriggerMetadata from sub-map', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.triggerMetadata.keywordFilter, contains('badword'));
        expect(rule.triggerMetadata.regexPatterns, isEmpty);
        expect(rule.triggerMetadata.presets, isEmpty);
      });

      test('parses actions list', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.action, hasLength(1));
        expect(rule.action.first.type, equals(ActionType.blockMessage));
      });

      test('parses exemptRoles as Snowflake list', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.exemptRoles, hasLength(1));
        expect(rule.exemptRoles.first, equals(Snowflake('111222333')));
      });

      test('parses exemptChannels as Snowflake list', () async {
        final rule = await serializer.serialize(normalizedPayload());

        expect(rule.exemptChannels, hasLength(1));
        expect(rule.exemptChannels.first, equals(Snowflake('444555666')));
      });
    });

    group('deserialize()', () {
      test('produces map with expected keys', () async {
        final rule = await serializer.serialize(normalizedPayload());
        final result = serializer.deserialize(rule);

        expect(result['name'], equals('No Profanity'));
        expect(
          result['event_type'],
          equals(AutoModerationEventType.messageSend.value),
        );
        expect(result['trigger_type'], equals(TriggerType.keyword.value));
        expect(result['enabled'], isTrue);
      });

      test('trigger_metadata is a sub-map with expected keys', () async {
        final rule = await serializer.serialize(normalizedPayload());
        final result = serializer.deserialize(rule);

        expect(result['trigger_metadata'], isA<Map>());
        expect(
          result['trigger_metadata']['keyword_filter'],
          contains('badword'),
        );
      });

      test('actions are serialized as list of maps', () async {
        final rule = await serializer.serialize(normalizedPayload());
        final result = serializer.deserialize(rule);

        expect(result['actions'], isA<List>());
        expect(result['actions'], hasLength(1));
        expect(
          result['actions'].first['type'],
          equals(ActionType.blockMessage.value),
        );
      });
    });

    group('normalize()', () {
      test('writes to cache with guildRules key', () async {
        await serializer.normalize(rawDiscordPayload());

        final expectedKey = CacheKey().guildRules('987654321', '100200300');
        expect(cache.store.containsKey(expectedKey), isTrue);
      });

      test('renames guild_id to guildId', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result, containsPair('guildId', '987654321'));
        expect(result.containsKey('guild_id'), isFalse);
      });

      test('renames creator_id to creatorId', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result, containsPair('creatorId', '444555666'));
      });

      test('parses exempt_roles as Snowflake list', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result['exemptRoles'], isA<List<Snowflake>>());
        expect(result['exemptRoles'], hasLength(1));
      });
    });

    group('round-trip', () {
      test('deserialize keeps the metadata of an action', () async {
        final actions = [
          {
            'type': 3,
            'metadata': {'duration_seconds': 60},
          },
        ];
        final rule = await serializer.serialize({
          ...normalizedPayload(),
          'actions': actions,
        });

        expect(serializer.deserialize(rule)['actions'], actions);
      });

      test('serialize then deserialize preserves key data', () async {
        final json = normalizedPayload();
        final rule = await serializer.serialize(json);
        final result = serializer.deserialize(rule);

        expect(result['name'], equals(json['name']));
        expect(result['enabled'], equals(json['enabled']));
        expect(result['event_type'], equals(json['eventType']));
        expect(result['trigger_type'], equals(json['triggerType']));
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wireRule() => {
        'id': '969707018069872670',
        'guild_id': '613425648685547541',
        'name': 'Keyword Filter 1',
        'creator_id': '423457898095789043',
        'event_type': 1,
        'trigger_type': 4,
        'trigger_metadata': {
          'keyword_filter': ['cat*', '*dog'],
          'regex_patterns': ['^a+\$'],
          'presets': [1, 3],
          'allow_list': ['cats'],
          'mention_total_limit': 5,
          'mention_raid_protection_enabled': true,
        },
        'actions': [
          {'type': 1},
        ],
        'enabled': true,
        'exempt_roles': ['323456789012345678'],
        'exempt_channels': ['423456789012345678', '523456789012345678'],
      };

      test('every commonly present field survives', () async {
        await expectRoundTrip<AutoModerationRule>(serializer, wireRule(), {
          'AutoModerationRule.id': (r) =>
              expect(r.id.value, '969707018069872670'),
          'AutoModerationRule.guildId': (r) =>
              expect(r.guildId.value, '613425648685547541'),
          'AutoModerationRule.name': (r) => expect(r.name, 'Keyword Filter 1'),
          'AutoModerationRule.creatorId': (r) =>
              expect(r.creatorId.value, '423457898095789043'),
          'AutoModerationRule.eventTypes': (r) =>
              expect(r.eventTypes, AutoModerationEventType.messageSend),
          'AutoModerationRule.triggerTypes': (r) =>
              expect(r.triggerTypes, TriggerType.keywordPreset),
          'AutoModerationRule.triggerMetadata.keywordFilter': (r) =>
              expect(r.triggerMetadata.keywordFilter, ['cat*', '*dog']),
          'AutoModerationRule.triggerMetadata.regexPatterns': (r) =>
              expect(r.triggerMetadata.regexPatterns, ['^a+\$']),
          'AutoModerationRule.triggerMetadata.presets': (r) => expect(
            r.triggerMetadata.presets,
            [KeywordPresetType.profanity, KeywordPresetType.slurs],
          ),
          'AutoModerationRule.triggerMetadata.allowList': (r) =>
              expect(r.triggerMetadata.allowList, ['cats']),
          'AutoModerationRule.triggerMetadata.mentionTotalLimit': (r) =>
              expect(r.triggerMetadata.mentionTotalLimit, 5),
          'AutoModerationRule.triggerMetadata.mentionRaidProtectionEnabled': (
            r,
          ) => expect(r.triggerMetadata.mentionRaidProtectionEnabled, isTrue),
          'AutoModerationRule.action': (r) {
            expect(r.action, hasLength(1));
            expect(r.action.single.type, ActionType.blockMessage);
          },
          'AutoModerationRule.enabled': (r) => expect(r.enabled, isTrue),
          'AutoModerationRule.exemptRoles': (r) =>
              expect(r.exemptRoles.map((e) => e.value), ['323456789012345678']),
          'AutoModerationRule.exemptChannels': (r) => expect(
            r.exemptChannels.map((e) => e.value),
            ['423456789012345678', '523456789012345678'],
          ),
        });
      });

      test('guild_id merged by the datastore part as a Snowflake', () async {
        final raw = wireRule()..['guild_id'] = Snowflake('613425648685547541');

        await expectRoundTrip<AutoModerationRule>(serializer, raw, {
          'AutoModerationRule.guildId': (r) =>
              expect(r.guildId.value, '613425648685547541'),
        });
      });

      test('trigger metadata fields Discord omits per trigger type', () async {
        final raw = wireRule()
          ..['trigger_type'] = 3
          ..['trigger_metadata'] = <String, dynamic>{};

        await expectRoundTrip<AutoModerationRule>(serializer, raw, {
          'AutoModerationRule.triggerTypes': (r) =>
              expect(r.triggerTypes, TriggerType.spam),
          'AutoModerationRule.triggerMetadata.keywordFilter': (r) =>
              expect(r.triggerMetadata.keywordFilter, isEmpty),
          'AutoModerationRule.triggerMetadata.mentionTotalLimit': (r) =>
              expect(r.triggerMetadata.mentionTotalLimit, isNull),
        });
      });

      test('trigger metadata optional keys absent', () async {
        final raw = wireRule()
          ..['trigger_metadata'] = {
            'keyword_filter': ['cat*'],
          };

        await expectRoundTrip<AutoModerationRule>(serializer, raw, {
          'AutoModerationRule.triggerMetadata.keywordFilter': (r) =>
              expect(r.triggerMetadata.keywordFilter, ['cat*']),
          'AutoModerationRule.triggerMetadata.presets': (r) =>
              expect(r.triggerMetadata.presets, isEmpty),
        });
      });

      test('Discord documents no optional rule field', () async {
        await expectRoundTripWithoutOptionals(
          serializer,
          wireRule(),
          <String>{},
        );
      });

      test('action metadata survives', () async {
        final raw = wireRule()
          ..['actions'] = [
            {
              'type': 2,
              'metadata': {'channel_id': '123456789012345678'},
            },
            {
              'type': 3,
              'metadata': {'duration_seconds': 60},
            },
          ];

        await expectRoundTrip<AutoModerationRule>(serializer, raw, {
          'AutoModerationRule.action[0].metadata.channelId': (r) => expect(
            r.action[0].metadata?.channelId?.value,
            '123456789012345678',
          ),
          'AutoModerationRule.action[1].metadata.duration': (r) =>
              expect(r.action[1].metadata?.duration, 60),
        });
      });
    });
  });
}
