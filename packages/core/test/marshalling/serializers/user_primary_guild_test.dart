import 'package:mineral/api.dart' show User;
import 'package:mineral/src/api/common/primary_guild.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/user_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

Map<String, dynamic> _raw({Object? primaryGuild = 'absent'}) {
  final raw = <String, dynamic>{
    'id': '80351110224678912',
    'username': 'Nelly',
    'discriminator': '0',
    'global_name': 'Nelly',
    'avatar': '8342729096ea3675442027381ff50dfe',
    'bot': false,
    'public_flags': 64,
    'banner': null,
    'avatar_decoration_data': null,
  };
  if (primaryGuild != 'absent') {
    raw['primary_guild'] = primaryGuild;
  }
  return raw;
}

void main() {
  group('PrimaryGuild', () {
    test('fromJson reads the raw keys', () {
      final guild = PrimaryGuild.fromJson({
        'identity_guild_id': '1234647491267808778',
        'identity_enabled': true,
        'tag': 'DISC',
        'badge': '7d1734ae5a615e82bc7a4033b98fade8',
      });

      expect(guild.guildId, Snowflake('1234647491267808778'));
      expect(guild.isEnabled, isTrue);
      expect(guild.tag, 'DISC');
      expect(guild.badge, '7d1734ae5a615e82bc7a4033b98fade8');
    });

    test('fromJson accepts null fields', () {
      final guild = PrimaryGuild.fromJson({
        'identity_guild_id': null,
        'identity_enabled': null,
        'tag': null,
        'badge': null,
      });

      expect(guild.guildId, isNull);
      expect(guild.isEnabled, isNull);
      expect(guild.tag, isNull);
      expect(guild.badge, isNull);
    });

    test('toJson writes the raw keys', () {
      final json = {
        'identity_guild_id': '1234647491267808778',
        'identity_enabled': false,
        'tag': 'DISC',
        'badge': 'abc',
      };

      expect(PrimaryGuild.fromJson(json).toJson(), json);
    });
  });

  group('UserSerializer primary_guild', () {
    late UserSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = UserSerializer(
        FakeMarshaller(cache: cache),
        fakeEntityContext(),
      );
    });

    final primaryGuild = {
      'identity_guild_id': '1234647491267808778',
      'identity_enabled': true,
      'tag': 'DISC',
      'badge': '7d1734ae5a615e82bc7a4033b98fade8',
    };

    test('survives normalize then serialize', () async {
      await expectRoundTrip<User>(
        serializer,
        _raw(primaryGuild: primaryGuild),
        {
          'User.primaryGuild.guildId': (u) =>
              expect(u.primaryGuild?.guildId, Snowflake('1234647491267808778')),
          'User.primaryGuild.isEnabled': (u) =>
              expect(u.primaryGuild?.isEnabled, isTrue),
          'User.primaryGuild.tag': (u) => expect(u.primaryGuild?.tag, 'DISC'),
          'User.primaryGuild.badge': (u) =>
              expect(u.primaryGuild?.badge, '7d1734ae5a615e82bc7a4033b98fade8'),
        },
      );
    });

    test('survives the cache', () async {
      await serializer.normalize(_raw(primaryGuild: primaryGuild));
      final cached = cache.store.values.single as Map<String, dynamic>;
      final user = await serializer.serialize(cached);

      expect(user.primaryGuild?.tag, 'DISC');
    });

    test('deserialize writes it back', () async {
      final user = await roundTrip(
        serializer,
        _raw(primaryGuild: primaryGuild),
      );
      final map = serializer.deserialize(user);
      final back = await serializer.serialize(map);

      expect(back.primaryGuild?.tag, 'DISC');
      expect(back.primaryGuild?.isEnabled, isTrue);
    });

    test('absent primary_guild gives null', () async {
      final user = await roundTrip(serializer, _raw());

      expect(user.primaryGuild, isNull);
    });

    test('null primary_guild gives null', () async {
      final user = await roundTrip(serializer, _raw(primaryGuild: null));

      expect(user.primaryGuild, isNull);
      expect(serializer.deserialize(user)['primary_guild'], isNull);
    });
  });
}
