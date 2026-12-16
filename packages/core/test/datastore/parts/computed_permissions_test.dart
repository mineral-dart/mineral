import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/member_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/role_part.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/fake_websocket_orchestrator.dart';
import '../../helpers/ioc_test_helper.dart';
import '../../helpers/mocks.dart';

FakeResponse<Map<String, dynamic>> _permissions(String bits) =>
    FakeResponse<Map<String, dynamic>>(200, {'permissions': bits});

void main() {
  group('computed permissions routes', () {
    late FakeHttpClient http;
    late MemberPart member;
    late RolePart role;
    late void Function() restoreIoc;

    setUp(() {
      http = FakeHttpClient([_permissions('8')]);
      final dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
      member = MemberPart(FakeMarshaller(), dataStore);
      role = RolePart(FakeMarshaller(), dataStore);
    });

    tearDown(() => restoreIoc());

    test('member guild permissions', () async {
      final result = await member.fetchPermissions('222', '111');

      expect(http.calls.single.method, equals('GET'));
      expect(
        http.calls.single.path,
        equals('/guilds/222/permissions/member/111'),
      );
      expect(result.raw, equals(8));
      expect(result.has(Permission.administrator), isTrue);
    });

    test('member channel permissions without implicit', () async {
      final result = await member.fetchChannelPermissions('555', '111');

      expect(
        http.calls.single.path,
        equals('/channels/555/permissions/member/111'),
      );
      expect(http.requests.single.queryParameters, isEmpty);
      expect(result.raw, equals(8));
    });

    test('member channel permissions with implicit', () async {
      await member.fetchChannelPermissions('555', '111', implicit: false);

      expect(
        http.requests.single.queryParameters,
        equals({'implicit': 'false'}),
      );
    });

    test('role guild permissions', () async {
      final result = await role.fetchPermissions('222', '333');

      expect(http.calls.single.method, equals('GET'));
      expect(
        http.calls.single.path,
        equals('/guilds/222/permissions/role/333'),
      );
      expect(result.raw, equals(8));
    });

    test('role channel permissions path and query', () async {
      await role.fetchChannelPermissions('555', '333', implicit: true);

      expect(
        http.calls.single.path,
        equals('/channels/555/permissions/role/333'),
      );
      expect(
        http.requests.single.queryParameters,
        equals({'implicit': 'true'}),
      );
    });
  });

  group('entity shortcuts', () {
    late MockDataStore ds;
    late _MemberPart memberPart;
    late _RolePart rolePart;
    late EntityContext ctx;

    setUp(() {
      memberPart = _MemberPart();
      rolePart = _RolePart();
      ds = MockDataStore();
      when(() => ds.member).thenReturn(memberPart);
      when(() => ds.role).thenReturn(rolePart);
      ctx = EntityContext(
        datastore: ds,
        wss: FakeWebsocketOrchestrator(),
        logger: FakeLogger(),
        runtimeState: RuntimeState(),
      );
    });

    Member buildMember() => Member(
      ctx: ctx,
      id: Snowflake('111000111000111000'),
      username: 'u',
      nickname: null,
      globalName: null,
      discriminator: '0',
      assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
      flags: MemberFlagsManager([], ctx: ctx),
      premiumSince: null,
      publicFlags: 0,
      roles: MemberRoleManager(
        [],
        Snowflake('222000222000222000'),
        Snowflake('111000111000111000'),
        ctx: ctx,
      ),
      isBot: false,
      isPending: false,
      timeout: MemberTimeout(duration: null),
      mfaEnabled: false,
      locale: null,
      premiumType: PremiumTier.none,
      joinedAt: null,
      permissions: Permissions.fromInt(0),
      accentColor: null,
      guildId: Snowflake('222000222000222000'),
    );

    Role buildRole() => Role(
      ctx: ctx,
      id: Snowflake('444000444000444000'),
      name: 'r',
      color: Color.of(0),
      hoist: false,
      position: 1,
      permissions: Permissions.fromInt(0),
      managed: false,
      mentionable: false,
      flags: 0,
      icon: null,
      unicodeEmoji: null,
      guildId: Snowflake('222000222000222000'),
    );

    test('Member.fetchPermissions', () async {
      final result = await buildMember().fetchPermissions();

      expect(result.raw, equals(1));
      expect(
        memberPart.calls,
        equals(['guild 222000222000222000 111000111000111000']),
      );
    });

    test('Member.fetchPermissionsIn', () async {
      await buildMember().fetchPermissionsIn('555', implicit: false);

      expect(
        memberPart.calls,
        equals(['channel 555 111000111000111000 false']),
      );
    });

    test('Role.fetchPermissions', () async {
      final result = await buildRole().fetchPermissions();

      expect(result.raw, equals(2));
      expect(
        rolePart.calls,
        equals(['guild 222000222000222000 444000444000444000']),
      );
    });

    test('Role.fetchPermissionsIn', () async {
      await buildRole().fetchPermissionsIn('555');

      expect(rolePart.calls, equals(['channel 555 444000444000444000 null']));
    });
  });
}

final class _MemberPart extends Mock implements MemberPartContract {
  final List<String> calls = [];

  @override
  Future<Permissions> fetchPermissions(Object guildId, Object userId) async {
    calls.add('guild $guildId $userId');
    return Permissions.fromInt(1);
  }

  @override
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object userId, {
    bool? implicit,
  }) async {
    calls.add('channel $channelId $userId $implicit');
    return Permissions.fromInt(1);
  }
}

final class _RolePart extends Mock implements RolePartContract {
  final List<String> calls = [];

  @override
  Future<Permissions> fetchPermissions(Object guildId, Object roleId) async {
    calls.add('guild $guildId $roleId');
    return Permissions.fromInt(2);
  }

  @override
  Future<Permissions> fetchChannelPermissions(
    Object channelId,
    Object roleId, {
    bool? implicit,
  }) async {
    calls.add('channel $channelId $roleId $implicit');
    return Permissions.fromInt(2);
  }
}
