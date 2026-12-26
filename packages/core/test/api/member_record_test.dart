import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/mocks.dart';

Member _member(EntityContext ctx, int id, {required bool isBot}) => Member(
  ctx: ctx,
  id: Snowflake('$id'),
  username: 'member-$id',
  nickname: null,
  globalName: null,
  discriminator: '0',
  assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
  flags: MemberFlagsManager([], ctx: ctx),
  premiumSince: null,
  publicFlags: 0,
  roles: MemberRoleManager([], Snowflake('7'), Snowflake('$id'), ctx: ctx),
  isBot: isBot,
  isPending: false,
  timeout: MemberTimeout(duration: null),
  mfaEnabled: false,
  locale: null,
  premiumType: PremiumTier.none,
  joinedAt: null,
  permissions: Permissions.fromInt(0),
  accentColor: null,
  guildId: Snowflake('7'),
);

MemberRecord _record(int count) {
  final ctx = fakeEntityContext(dataStore: MockDataStore());
  return MemberRecord({
    for (var id = 1; id <= count; id++)
      Snowflake('$id'): _member(ctx, id, isBot: id.isEven),
  });
}

void main() {
  group('MemberRecord', () {
    test('splits humans and bots', () {
      final record = _record(4);

      expect(record.humans.keys, [Snowflake('1'), Snowflake('3')]);
      expect(record.bots.keys, [Snowflake('2'), Snowflake('4')]);
    });

    test('stays fast with 20 000 members', () {
      final record = _record(20000);
      final watch = Stopwatch()..start();

      expect(record.humans, hasLength(10000));
      expect(record.bots, hasLength(10000));
      expect(watch.elapsed, lessThan(const Duration(milliseconds: 500)));
    });
  });
}
