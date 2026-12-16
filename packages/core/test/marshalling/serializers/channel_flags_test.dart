import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/channel_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_entity_context.dart';
import '../../helpers/fake_marshaller.dart';

const _obfuscated = 1 << 17;

Map<String, dynamic> _raw(
  int type, {
  int? flags,
  String name = '___hidden___',
}) {
  final raw = <String, dynamic>{
    'id': '100000000000000001',
    'guild_id': '200000000000000001',
    'type': type,
    'name': name,
    'position': 3,
    'parent_id': '100000000000000009',
    'permission_overwrites': [
      {'id': '200000000000000001', 'type': 0, 'allow': '0', 'deny': '1024'},
    ],
  };
  if (flags != null) {
    raw['flags'] = flags;
  }
  return raw;
}

void main() {
  group('ChannelFlag', () {
    test('values match the Discord bit positions', () {
      expect(ChannelFlag.pinned.value, 1 << 1);
      expect(ChannelFlag.requireTag.value, 1 << 4);
      expect(ChannelFlag.hideMediaDownloadOptions.value, 1 << 15);
      expect(ChannelFlag.obfuscated.value, 1 << 17);
      expect(ChannelFlag.spoiler.value, 1 << 21);
    });
  });

  group('obfuscated guild channels', () {
    late ChannelSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = ChannelSerializer(
        FakeMarshaller(cache: cache),
        fakeEntityContext(),
      );
    });

    final types = {
      'text': 0,
      'voice': 2,
      'category': 4,
      'announcement': 5,
      'stage': 13,
      'forum': 15,
    };

    for (final entry in types.entries) {
      group(entry.key, () {
        test('keeps the obfuscated flag through the cache', () async {
          await serializer.normalize(_raw(entry.value, flags: _obfuscated));

          final cached = cache.store.values.single as Map<String, dynamic>;
          final channel = await serializer.serialize(cached) as GuildChannel;

          expect(channel.isObfuscated, isTrue);
          expect(channel.properties.isObfuscated, isTrue);
          expect(channel.properties.flags, _obfuscated);
          expect(channel.properties.channelFlags, [ChannelFlag.obfuscated]);
          expect(channel.name, '___hidden___');
          expect(channel.position, 3);
        });

        test('keeps the obfuscated flag when written back', () async {
          await serializer.normalize(_raw(entry.value, flags: _obfuscated));
          final cached = cache.store.values.single as Map<String, dynamic>;
          final channel = await serializer.serialize(cached) as GuildChannel;

          final written = await serializer.deserialize(channel);

          expect(written['flags'], _obfuscated);
        });

        test('is not obfuscated without the flag', () async {
          await serializer.normalize(_raw(entry.value, name: 'general'));

          final cached = cache.store.values.single as Map<String, dynamic>;
          final channel = await serializer.serialize(cached) as GuildChannel;

          expect(channel.isObfuscated, isFalse);
          expect(channel.properties.channelFlags, isEmpty);
          expect(channel.name, 'general');
        });
      });
    }

    test('decodes several flags', () async {
      await serializer.normalize(_raw(0, flags: (1 << 1) | (1 << 17)));
      final cached = cache.store.values.single as Map<String, dynamic>;
      final channel = await serializer.serialize(cached) as GuildChannel;

      expect(channel.properties.channelFlags, [
        ChannelFlag.pinned,
        ChannelFlag.obfuscated,
      ]);
    });
  });
}
