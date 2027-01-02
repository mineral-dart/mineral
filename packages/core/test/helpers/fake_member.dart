import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/entity_context.dart';

Member fakeMember(EntityContext ctx) => Member(
  ctx: ctx,
  id: Snowflake('42'),
  username: 'bob',
  nickname: null,
  globalName: null,
  discriminator: '0',
  assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
  flags: MemberFlagsManager([], ctx: ctx),
  premiumSince: null,
  publicFlags: 0,
  roles: MemberRoleManager([], Snowflake('7'), Snowflake('42'), ctx: ctx),
  isBot: false,
  isPending: false,
  excludedUntil: null,
  mfaEnabled: false,
  locale: null,
  premiumType: .none,
  joinedAt: null,
  permissions: Permissions.fromInt(0),
  accentColor: null,
  guildId: Snowflake('7'),
);
