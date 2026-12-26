import 'package:mineral_test/mineral_test.dart';
import 'package:mineral_test/src/simulators/interaction_payloads.dart';
import 'package:test/test.dart';

void main() {
  final user = TestUserBuilder().withUsername('alice').build();
  final guild = TestGuildBuilder().withName('Mineral').ownedBy(user).build();
  final member = TestMemberBuilder().ofGuild(guild).withUser(user).build();
  final channel = TestChannelBuilder().ofGuild(guild).build();
  final role = TestRoleBuilder().ofGuild(guild).build();
  final payloads = InteractionPayloads(SimulationIds());

  Map<String, dynamic>? resolved(
    Map<String, Object?> options, {
    TestGuild? guild,
  }) {
    final payload = payloads.command(
      path: 'run',
      options: options,
      user: user,
      channel: channel,
      guild: guild,
      memberOf: (id) => guild != null && id == member.id ? member : null,
    );
    return (payload['data'] as Map<String, dynamic>)['resolved']
        as Map<String, dynamic>?;
  }

  test('guild options carry the chosen entities like Discord', () {
    final data = resolved({
      'user': user,
      'channel': channel,
      'role': role,
    }, guild: guild)!;

    expect(data['users'], {user.id: user.toRawJson()});
    final rawMember = (data['members'] as Map)[user.id] as Map;
    expect(rawMember['roles'], isEmpty);
    expect(rawMember.keys, isNot(contains('user')));
    expect(rawMember.keys, isNot(contains('deaf')));
    expect(rawMember.keys, isNot(contains('mute')));
    expect((data['roles'] as Map)[role.id], containsPair('name', role.name));
    expect(
      (data['channels'] as Map)[channel.id],
      containsPair('name', channel.name),
    );
    expect(
      ((data['channels'] as Map)[channel.id] as Map).keys,
      isNot(contains('permission_overwrites')),
    );
    expect(
      (data['channels'] as Map)[channel.id],
      allOf(
        containsPair('permissions', '0'),
        containsPair('app_permissions', '0'),
      ),
    );
  });

  test('a member option carries its user and member data', () {
    final data = resolved({'member': member}, guild: guild)!;

    expect((data['users'] as Map).keys, [user.id]);
    expect((data['members'] as Map).keys, [user.id]);
  });

  test('a user option in a DM carries no member data', () {
    final data = resolved({'user': user})!;

    expect((data['users'] as Map).keys, [user.id]);
    expect(data, isNot(contains('members')));
  });

  test('scalar options carry no resolved data', () {
    expect(resolved({'text': 'hi', 'count': 2}, guild: guild), isNull);
  });
}
