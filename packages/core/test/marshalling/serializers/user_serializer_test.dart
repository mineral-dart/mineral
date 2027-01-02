import 'package:mineral/src/api/common/premium_tier.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/cache_key.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/user_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('UserSerializer', () {
    late UserSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = UserSerializer(
        FakeMarshaller(cache: cache),
        fakeEntityContext(),
      );
    });

    Map<String, dynamic> normalizedPayload() => {
      'id': '444555666',
      'username': 'testuser',
      'discriminator': '1234',
      'flags': 64,
      'public_flags': 64,
      'avatar': 'abc123hash',
      'is_bot': false,
      'system': false,
      'mfa_enabled': true,
      'locale': 'en-US',
      'verified': true,
      'email': 'test@example.com',
      'premium_type': null,
      'assets': {
        'user_id': '444555666',
        'avatar': 'abc123hash',
        'avatar_decoration': null,
        'banner': null,
      },
    };

    Map<String, dynamic> rawDiscordPayload() => {
      'id': '444555666',
      'username': 'testuser',
      'discriminator': '1234',
      'flags': 64,
      'public_flags': 64,
      'avatar': 'abc123hash',
      'bot': false,
      'system': false,
      'mfa_enabled': true,
      'locale': 'en-US',
      'verified': true,
      'email': 'test@example.com',
      'premium_type': null,
      'avatar_decoration_data': null,
      'banner': null,
    };

    group('serialize()', () {
      test('maps all scalar fields correctly', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(user, isA<User>());
        expect(user.id, equals('444555666'));
        expect(user.username, equals('testuser'));
        expect(user.discriminator, equals('1234'));
        expect(user.flags, equals(64));
        expect(user.publicFlags, equals(64));
        expect(user.avatar, equals('abc123hash'));
        expect(user.bot, isFalse);
        expect(user.system, isFalse);
        expect(user.mfaEnabled, isTrue);
        expect(user.locale, equals('en-US'));
        expect(user.verified, isTrue);
        expect(user.email, equals('test@example.com'));
      });

      test('createdAt comes from the id', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(user.createdAt, user.id.createdAt);
      });

      test('deserialize does not write created_at', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(serializer.deserialize(user), isNot(contains('created_at')));
      });

      test('defaults premiumType to none when null', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(user.premiumType, equals(PremiumTier.none));
      });

      test('builds UserAssets with avatar when present', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(user.assets.avatar, isNotNull);
      });

      test(
        'builds UserAssets with null avatarDecoration when absent',
        () async {
          final user = await serializer.serialize(normalizedPayload());

          expect(user.assets.avatarDecoration, isNull);
        },
      );

      test('builds UserAssets with null banner when absent', () async {
        final user = await serializer.serialize(normalizedPayload());

        expect(user.assets.banner, isNull);
      });
    });

    group('deserialize()', () {
      test('produces map with expected keys', () async {
        final user = await serializer.serialize(normalizedPayload());
        final result = serializer.deserialize(user);

        expect(result['id'], equals('444555666'));
        expect(result['username'], equals('testuser'));
        expect(result['discriminator'], equals('1234'));
        expect(result['flags'], equals(64));
        expect(result['public_flags'], equals(64));
        expect(result['avatar'], equals('abc123hash'));
        expect(result['is_bot'], isFalse);
        expect(result['system'], isFalse);
        expect(result['mfa_enabled'], isTrue);
        expect(result['locale'], equals('en-US'));
        expect(result['verified'], isTrue);
        expect(result['email'], equals('test@example.com'));
      });

      test('assets sub-map contains avatar hash', () async {
        final user = await serializer.serialize(normalizedPayload());
        final result = serializer.deserialize(user);

        expect(result['assets'], isA<Map>());
        expect(result['assets']['avatar'], equals('abc123hash'));
        expect(result['assets']['avatar_decoration'], isNull);
        expect(result['assets']['banner'], isNull);
      });
    });

    group('normalize()', () {
      test('writes to cache with user key', () async {
        await serializer.normalize(rawDiscordPayload());

        final expectedKey = CacheKey().user('444555666');
        expect(cache.store.containsKey(expectedKey), isTrue);
      });

      test('renames bot to is_bot', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result, containsPair('is_bot', false));
        expect(result.containsKey('bot'), isFalse);
      });

      test('builds assets sub-map', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result['assets'], isA<Map>());
        expect(result['assets']['avatar'], equals('abc123hash'));
      });
    });

    group('round-trip', () {
      test('serialize then deserialize preserves key data', () async {
        final json = normalizedPayload();
        final user = await serializer.serialize(json);
        final result = serializer.deserialize(user);

        expect(result['username'], equals(json['username']));
        expect(result['discriminator'], equals(json['discriminator']));
        expect(result['flags'], equals(json['flags']));
        expect(result['is_bot'], equals(json['is_bot']));
        expect(result['locale'], equals(json['locale']));
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wireUser() => {
        'id': '80351110224678912',
        'username': 'Nelly',
        'discriminator': '0',
        'global_name': 'Nelly',
        'avatar': '8342729096ea3675442027381ff50dfe',
        'bot': true,
        'system': false,
        'mfa_enabled': true,
        'banner': '06c16474723fe537c283b8efa61a30c8',
        'accent_color': 16711680,
        'locale': 'en-US',
        'verified': true,
        'email': 'nelly@discord.com',
        'flags': 64,
        'premium_type': 2,
        'public_flags': 64,
        'avatar_decoration_data': {
          'asset': 'a_deco_hash',
          'sku_id': '1144058844004233369',
        },
      };

      test('every commonly present field survives', () async {
        await expectRoundTrip<User>(serializer, wireUser(), {
          'User.id': (u) => expect(u.id.value, '80351110224678912'),
          'User.username': (u) => expect(u.username, 'Nelly'),
          'User.discriminator': (u) => expect(u.discriminator, '0'),
          'User.avatar': (u) =>
              expect(u.avatar, '8342729096ea3675442027381ff50dfe'),
          'User.bot': (u) => expect(u.bot, isTrue),
          'User.system': (u) => expect(u.system, isFalse),
          'User.mfaEnabled': (u) => expect(u.mfaEnabled, isTrue),
          'User.locale': (u) => expect(u.locale, 'en-US'),
          'User.verified': (u) => expect(u.verified, isTrue),
          'User.email': (u) => expect(u.email, 'nelly@discord.com'),
          'User.flags': (u) => expect(u.flags, 64),
          'User.publicFlags': (u) => expect(u.publicFlags, 64),
          'User.premiumType': (u) => expect(u.premiumType, PremiumTier.game),
          'User.assets.avatar': (u) =>
              expect(u.assets.avatar?.hash, '8342729096ea3675442027381ff50dfe'),
          'User.assets.banner': (u) =>
              expect(u.assets.banner?.hash, '06c16474723fe537c283b8efa61a30c8'),
          'User.assets.avatarDecoration': (u) =>
              expect(u.assets.avatarDecoration?.hash, 'a_deco_hash'),
        });
      });

      test('optional fields absent', () async {
        await expectRoundTripWithoutOptionals(serializer, wireUser(), {
          'bot',
          'system',
          'mfa_enabled',
          'banner',
          'accent_color',
          'locale',
          'verified',
          'email',
          'flags',
          'premium_type',
          'public_flags',
          'avatar_decoration_data',
          'global_name',
        });
      });

      test('absent optionals leave assets and premium defaults', () async {
        final raw = wireUser()
          ..remove('banner')
          ..remove('premium_type')
          ..remove('avatar_decoration_data');

        await expectRoundTrip<User>(serializer, raw, {
          'User.assets.banner': (u) => expect(u.assets.banner, isNull),
          'User.assets.avatarDecoration': (u) =>
              expect(u.assets.avatarDecoration, isNull),
          'User.premiumType': (u) => expect(u.premiumType, PremiumTier.none),
        });
      });
    });
  });
}
