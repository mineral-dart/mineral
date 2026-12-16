import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/permissions.dart' as permissions;
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/role_part.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/role_serializer.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/fake_websocket_orchestrator.dart';
import '../../helpers/ioc_test_helper.dart';
import '../../helpers/mocks.dart';
import '../../helpers/serializer_round_trip.dart';

class _MockRolePart extends Mock implements RolePartContract {}

Map<String, dynamic> _wireRole({Map<String, dynamic>? colors}) => {
  'id': '123456789',
  'name': 'Admin',
  'color': 11127295,
  if (colors != null) 'colors': colors,
  'hoist': true,
  'icon': null,
  'unicode_emoji': null,
  'position': 3,
  'permissions': '8',
  'managed': false,
  'mentionable': true,
  'flags': 0,
  'guild_id': '987654321',
};

void main() {
  group('RoleColors', () {
    test('fromJson reads the three Discord keys', () {
      final colors = RoleColors.fromJson({
        'primary_color': 11127295,
        'secondary_color': 16759788,
        'tertiary_color': 16761760,
      });

      expect(colors.primary.toInt(), equals(11127295));
      expect(colors.secondary!.toInt(), equals(16759788));
      expect(colors.tertiary!.toInt(), equals(16761760));
      expect(colors.isGradient, isTrue);
      expect(colors.isHolographic, isTrue);
    });

    test('fromJson keeps null secondary and tertiary', () {
      final colors = RoleColors.fromJson({
        'primary_color': 0,
        'secondary_color': null,
        'tertiary_color': null,
      });

      expect(colors.secondary, isNull);
      expect(colors.tertiary, isNull);
      expect(colors.isGradient, isFalse);
      expect(colors.isHolographic, isFalse);
    });

    test('two colors is a gradient but not holographic', () {
      final colors = RoleColors(primary: Color.of(1), secondary: Color.of(2));

      expect(colors.isGradient, isTrue);
      expect(colors.isHolographic, isFalse);
    });

    test('toJson writes the three Discord keys', () {
      final json = RoleColors(
        primary: Color.of(5),
        secondary: Color.of(6),
      ).toJson();

      expect(
        json,
        equals({
          'primary_color': 5,
          'secondary_color': 6,
          'tertiary_color': null,
        }),
      );
    });
  });

  group('RoleSerializer colors', () {
    late RoleSerializer serializer;

    setUp(() {
      serializer = RoleSerializer(
        FakeMarshaller(cache: FakeCacheProvider()),
        fakeEntityContext(),
      );
    });

    test('round trip builds colors from the wire object', () async {
      final role = await roundTrip(
        serializer,
        _wireRole(
          colors: {
            'primary_color': 11127295,
            'secondary_color': 16759788,
            'tertiary_color': 16761760,
          },
        ),
      );

      expect(role.colors.primary.toInt(), equals(11127295));
      expect(role.colors.secondary!.toInt(), equals(16759788));
      expect(role.colors.tertiary!.toInt(), equals(16761760));
      expect(role.colors.isHolographic, isTrue);
    });

    test('falls back to the primary color when colors is absent', () async {
      final role = await roundTrip(serializer, _wireRole());

      expect(role.colors.primary.toInt(), equals(11127295));
      expect(role.colors.secondary, isNull);
      expect(role.colors.tertiary, isNull);
    });

    test('normalize keeps the raw colors object', () async {
      final raw = {
        'primary_color': 1,
        'secondary_color': 2,
        'tertiary_color': null,
      };
      final normalized = await serializer.normalize(_wireRole(colors: raw));

      expect(normalized['colors'], equals(raw));
    });

    test('deserialize writes colors back', () async {
      final role = await roundTrip(
        serializer,
        _wireRole(
          colors: {
            'primary_color': 1,
            'secondary_color': 2,
            'tertiary_color': null,
          },
        ),
      );

      expect(
        serializer.deserialize(role)['colors'],
        equals({
          'primary_color': 1,
          'secondary_color': 2,
          'tertiary_color': null,
        }),
      );
    });
  });

  group('Role write side', () {
    late _MockRolePart part;
    late Role role;

    setUp(() {
      part = _MockRolePart();
      final ds = MockDataStore();
      when(() => ds.role).thenReturn(part);
      when(
        () => part.update(
          id: any(named: 'id'),
          guildId: any(named: 'guildId'),
          payload: any(named: 'payload'),
          reason: any(named: 'reason'),
        ),
      ).thenAnswer((_) async => null);
      role = Role(
        ctx: EntityContext(
          datastore: ds,
          wss: FakeWebsocketOrchestrator(),
          logger: FakeLogger(),
          runtimeState: RuntimeState(),
        ),
        id: Snowflake('444000444000444000'),
        name: 'r',
        color: Color.of(0),
        hoist: false,
        position: 1,
        permissions: permissions.Permissions.fromInt(0),
        managed: false,
        mentionable: false,
        flags: 0,
        icon: null,
        unicodeEmoji: null,
        guildId: Snowflake('222000222000222000'),
      );
    });

    test('colors defaults to the legacy color', () {
      expect(role.colors.primary.toInt(), equals(0));
      expect(role.colors.isGradient, isFalse);
    });

    test('setColors sends the colors object', () async {
      await role.setColors(
        RoleColors(primary: Color.of(1), secondary: Color.of(2)),
        reason: 'why',
      );

      verify(
        () => part.update(
          id: '444000444000444000',
          guildId: '222000222000222000',
          reason: 'why',
          payload: {
            'colors': {
              'primary_color': 1,
              'secondary_color': 2,
              'tertiary_color': null,
            },
          },
        ),
      ).called(1);
    });

    test('update sends colors when given', () async {
      await role.update(colors: RoleColors(primary: Color.of(7)));

      verify(
        () => part.update(
          id: any(named: 'id'),
          guildId: any(named: 'guildId'),
          reason: any(named: 'reason'),
          payload: {
            'colors': {
              'primary_color': 7,
              'secondary_color': null,
              'tertiary_color': null,
            },
          },
        ),
      ).called(1);
    });
  });

  group('RolePart.create colors', () {
    late FakeHttpClient http;
    late void Function() restoreIoc;

    tearDown(() => restoreIoc());

    Future<void> create({RoleColors? colors}) async {
      http = FakeHttpClient([
        FakeResponse<Map<String, dynamic>>(200, {
          'id': '333',
          'name': 'n',
          'color': 0,
          'hoist': false,
          'position': 1,
          'permissions': '0',
          'managed': false,
          'mentionable': false,
          'flags': 0,
        }),
      ]);
      final ds = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: ds).restore;
      await RolePart(
        FakeMarshaller(),
        ds,
      ).create('222', 'n', [], Color.of(0), false, false, null, colors: colors);
    }

    test('sends colors when set', () async {
      await create(colors: RoleColors(primary: Color.of(9)));

      expect(
        (http.requests.single.body as Map)['colors'],
        equals({
          'primary_color': 9,
          'secondary_color': null,
          'tertiary_color': null,
        }),
      );
    });

    test('omits colors when not set', () async {
      await create();

      expect((http.requests.single.body as Map).containsKey('colors'), isFalse);
    });
  });
}
