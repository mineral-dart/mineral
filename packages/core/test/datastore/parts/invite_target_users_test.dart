import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/invite.dart';
import 'package:mineral/src/api/guild/invite_target_users_job_status.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/invite_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_logger.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/fake_websocket_orchestrator.dart';
import '../../helpers/ioc_test_helper.dart';

Map<String, dynamic> _inviteResponse() => {
  'code': 'abc123',
  'type': 0,
  'channel_id': '111111111111111111',
  'guild_id': '222222222222222222',
  'inviter': {'id': '333333333333333333'},
  'max_age': 86400,
  'max_uses': 0,
  'temporary': false,
  'created_at': '2024-01-01T00:00:00.000Z',
  'expires_at': null,
};

final class _RecordingInvitePart implements InvitePartContract {
  final List<String> calls = [];

  @override
  Future<void> updateTargetUsers(String code, List<Object> userIds) async {
    calls.add('update $code $userIds');
  }

  @override
  Future<void> addTargetUser(String code, Object userId) async {
    calls.add('add $code $userId');
  }

  @override
  Future<void> removeTargetUser(String code, Object userId) async {
    calls.add('remove $code $userId');
  }

  @override
  Future<void> bulkAddTargetUsers(String code, List<Object> userIds) async {
    calls.add('bulkAdd $code $userIds');
  }

  @override
  Future<void> bulkRemoveTargetUsers(String code, List<Object> userIds) async {
    calls.add('bulkRemove $code $userIds');
  }

  @override
  Future<InviteTargetUsersJobStatus> fetchTargetUsersJobStatus(
    String code,
  ) async {
    calls.add('status $code');
    return InviteTargetUsersJobStatus(
      status: InviteTargetUsersJobState.completed,
      totalUsers: 1,
      processedUsers: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FakeDataStore implements DataStoreContract {
  @override
  final InvitePartContract invite;

  _FakeDataStore(this.invite);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('InvitePart target users', () {
    late FakeHttpClient http;
    late InvitePart part;
    late void Function() restoreIoc;

    void rebuild([List<Object> outcomes = const []]) {
      http = FakeHttpClient(outcomes);
      final dataStore = FakeDataStore(http);
      final marshaller = FakeMarshaller();
      restoreIoc = createTestIoc(
        dataStore: dataStore,
        marshaller: marshaller,
      ).restore;
      part = InvitePart(marshaller, dataStore);
    }

    tearDown(() => restoreIoc());

    test('create sends role_ids and target_user_ids', () async {
      rebuild([FakeResponse<Map<String, dynamic>>(200, _inviteResponse())]);

      await part.create(
        channelId: '111',
        roleIds: ['5', 6],
        targetUserIds: [7, '8'],
      );

      expect(http.requests.single.body, {
        'role_ids': ['5', '6'],
        'target_user_ids': ['7', '8'],
      });
    });

    test('create omits them by default', () async {
      rebuild([FakeResponse<Map<String, dynamic>>(200, _inviteResponse())]);

      await part.create(channelId: '111');

      expect(http.requests.single.body, isEmpty);
    });

    test('fetchTargetUsers reads the csv Discord answers', () async {
      rebuild([FakeResponse<String>(200, 'user_id\n111\n222\n')]);

      final users = await part.fetchTargetUsers('abc');

      expect(http.calls.single.method, equals('GET'));
      expect(http.calls.single.path, equals('/invites/abc/target-users'));
      expect(users, equals([Snowflake('111'), Snowflake('222')]));
    });

    test('fetchTargetUsers answers an empty list for an empty body', () async {
      rebuild([FakeResponse<Map<String, dynamic>>(200, <String, dynamic>{})]);

      expect(await part.fetchTargetUsers('abc'), isEmpty);
    });

    test('addTargetUser uses PUT /invites/:code/target-users/:id', () async {
      rebuild();
      await part.addTargetUser('abc', 42);

      expect(http.calls.single.method, equals('PUT'));
      expect(http.calls.single.path, equals('/invites/abc/target-users/42'));
    });

    test('removeTargetUser uses DELETE', () async {
      rebuild();
      await part.removeTargetUser('abc', '42');

      expect(http.calls.single.method, equals('DELETE'));
      expect(http.calls.single.path, equals('/invites/abc/target-users/42'));
    });

    test('bulkAddTargetUsers posts user_ids to bulk-add', () async {
      rebuild();
      await part.bulkAddTargetUsers('abc', [1, '2']);

      expect(http.calls.single.method, equals('POST'));
      expect(
        http.calls.single.path,
        equals('/invites/abc/target-users/bulk-add'),
      );
      expect(http.requests.single.body, {
        'user_ids': ['1', '2'],
      });
    });

    test('bulkRemoveTargetUsers posts user_ids to bulk-delete', () async {
      rebuild();
      await part.bulkRemoveTargetUsers('abc', [1, '2']);

      expect(http.calls.single.method, equals('POST'));
      expect(
        http.calls.single.path,
        equals('/invites/abc/target-users/bulk-delete'),
      );
      expect(http.requests.single.body, {
        'user_ids': ['1', '2'],
      });
    });

    test('updateTargetUsers uploads a CSV as target_users_file', () async {
      rebuild();
      await part.updateTargetUsers('abc', [1, '2']);

      final request = http.requests.single;
      expect(http.calls.single.method, equals('PUT'));
      expect(http.calls.single.path, equals('/invites/abc/target-users'));
      expect(request.type, equals(RequestType.formData));
      expect(request.files, hasLength(1));
      expect(request.files.single.field, equals('target_users_file'));
      expect(
        await request.files.single.finalize().bytesToString(),
        equals('user_id\n1\n2\n'),
      );
    });

    test('the CSV can be sent again after a rate limit', () async {
      rebuild();
      await part.updateTargetUsers('abc', [1, '2']);

      final file = http.requests.single.files.single;
      expect(await file.finalize().bytesToString(), equals('user_id\n1\n2\n'));
      expect(await file.finalize().bytesToString(), equals('user_id\n1\n2\n'));
    });

    test('fetchTargetUsersJobStatus parses the job', () async {
      rebuild([
        FakeResponse<Map<String, dynamic>>(200, {
          'status': 3,
          'total_users': 100,
          'processed_users': 41,
          'created_at': '2025-01-08T12:00:00.000000+00:00',
          'completed_at': null,
          'error_message': 'Failed to parse CSV file',
        }),
      ]);

      final status = await part.fetchTargetUsersJobStatus('abc');

      expect(http.calls.single.method, equals('GET'));
      expect(
        http.calls.single.path,
        equals('/invites/abc/target-users/job-status'),
      );
      expect(status.status, equals(InviteTargetUsersJobState.failed));
      expect(status.totalUsers, equals(100));
      expect(status.processedUsers, equals(41));
      expect(status.createdAt, equals(DateTime.utc(2025, 1, 8, 12)));
      expect(status.completedAt, isNull);
      expect(status.errorMessage, equals('Failed to parse CSV file'));
    });
  });

  group('Invite delegation', () {
    test('forwards to the invite part', () async {
      final part = _RecordingInvitePart();
      final invite = Invite(
        ctx: EntityContext(
          datastore: _FakeDataStore(part),
          wss: FakeWebsocketOrchestrator(),
          logger: FakeLogger(),
          runtimeState: RuntimeState(),
        ),
        type: InviteType.guild,
        code: 'abc',
        maxAge: Duration.zero,
        maxUses: 0,
        isTemporary: false,
      );

      await invite.updateTargetUsers([1]);
      await invite.addTargetUser(2);
      await invite.removeTargetUser(3);
      await invite.bulkAddTargetUsers([4]);
      await invite.bulkRemoveTargetUsers([5]);
      final status = await invite.fetchTargetUsersJobStatus();

      expect(part.calls, [
        'update abc [1]',
        'add abc 2',
        'remove abc 3',
        'bulkAdd abc [4]',
        'bulkRemove abc [5]',
        'status abc',
      ]);
      expect(status.status, equals(InviteTargetUsersJobState.completed));
    });
  });
}
