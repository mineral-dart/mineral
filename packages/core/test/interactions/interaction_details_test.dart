import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_entity_context.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/raw_payloads.dart';

Map<String, dynamic> _entitlement({
  String sku = '500',
  bool deleted = false,
  bool? consumed,
  DateTime? startsAt,
  DateTime? endsAt,
}) => {
  'id': '1',
  'sku_id': sku,
  'application_id': '2',
  'user_id': '3',
  'type': 8,
  'deleted': deleted,
  'consumed': ?consumed,
  'starts_at': startsAt?.toIso8601String(),
  'ends_at': endsAt?.toIso8601String(),
};

Map<String, dynamic> _payload(Map<String, dynamic> data) => {
  'id': '10',
  'application_id': '11',
  'token': 'tok',
  'version': 1,
  'channel_id': '12',
  'user': rawUser('3'),
  'message': {'id': '13', 'channel_id': '12'},
  'data': data,
  'locale': 'fr',
  'guild_locale': 'en-US',
  'entitlements': [_entitlement()],
};

final class _Context(Map<String, dynamic> json) with InteractionDetailsMixin {
  @override
  final InteractionDetails details = InteractionDetails(json);
}

void main() {
  bool active(Map<String, dynamic> entitlement) => _Context({
    'entitlements': [entitlement],
  }).hasEntitlement(Snowflake('500'));

  final yesterday = DateTime.now().subtract(const Duration(days: 1));
  final tomorrow = DateTime.now().add(const Duration(days: 1));

  test('hasEntitlement ignores what gives no access now', () {
    expect(active(_entitlement()), isTrue);
    expect(active(_entitlement(startsAt: yesterday, endsAt: tomorrow)), isTrue);
    expect(active(_entitlement(consumed: false)), isTrue);

    expect(active(_entitlement(sku: '501')), isFalse);
    expect(active(_entitlement(deleted: true)), isFalse);
    expect(active(_entitlement(consumed: true)), isFalse);
    expect(active(_entitlement(endsAt: yesterday)), isFalse);
    expect(active(_entitlement(startsAt: tomorrow)), isFalse);
  });

  test('a payload without details gives nulls and an empty list', () {
    final context = _Context(const {});

    expect(context.locale, isNull);
    expect(context.guildLocale, isNull);
    expect(context.entitlements, isEmpty);
  });

  test('an unknown language is null', () {
    expect(_Context({'locale': 'xx'}).locale, isNull);
    expect(_Context({'locale': 'es-419'}).locale, Lang.esLA);
  });

  group('contexts read the payload', () {
    final marshaller = FakeMarshaller();
    final dataStore = FakeDataStore(FakeHttpClient());
    final ctx = fakeEntityContext();
    final member = {
      'user': rawUser('3'),
      'roles': <String>[],
      'joined_at': '2024-01-01T00:00:00.000Z',
      'flags': 0,
      'permissions': '0',
    };

    final contexts = <String, Future<ComponentContext> Function()>{
      'private select': () => PrivateSelectContext.fromMap(
        marshaller,
        dataStore,
        ctx,
        _payload({'custom_id': 'c'}),
      ),
      'guild select': () =>
          GuildSelectContext.fromMap(marshaller, dataStore, ctx, {
            ..._payload({'custom_id': 'c'}),
            'guild_id': '20',
            'member': member,
          }),
      'private modal': () => PrivateModalContext.fromMap(
        marshaller,
        ctx,
        _payload({'custom_id': 'c'}),
      ),
      'guild modal': () => GuildModalContext.fromMap(
        marshaller,
        dataStore as DataStoreContract,
        ctx,
        {
          ..._payload({'custom_id': 'c'}),
          'guild_id': '20',
          'member': member,
        },
      ),
    };

    for (final MapEntry(key: name, value: build) in contexts.entries) {
      test(name, () async {
        final context = await build();

        expect(context.locale, Lang.fr);
        expect(context.guildLocale, Lang.enUS);
        expect(context.hasEntitlement(Snowflake('500')), isTrue);
      });
    }
  });
}
