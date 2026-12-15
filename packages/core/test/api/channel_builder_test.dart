import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  group('ChannelBuilder thread', () {
    test('setAutoArchiveDuration emits auto_archive_duration', () {
      final builder = ChannelBuilder.thread(ChannelType.guildPublicThread)
        ..setName('t')
        ..setAutoArchiveDuration(const Duration(minutes: 1440));

      final json = builder.build();

      expect(json['auto_archive_duration'], 1440);
      expect(json.containsKey('default_auto_archive_duration'), isFalse);
    });

    test('setDefaultAutoArchiveDuration maps to auto_archive_duration', () {
      final builder = ChannelBuilder.thread(ChannelType.guildPrivateThread)
        ..setDefaultAutoArchiveDuration(const Duration(minutes: 60));

      final json = builder.build();

      expect(json['auto_archive_duration'], 60);
      expect(json.containsKey('default_auto_archive_duration'), isFalse);
    });
  });

  group('ChannelBuilder non-thread', () {
    test('forum keeps default_auto_archive_duration', () {
      final builder = ChannelBuilder.forum()
        ..setDefaultAutoArchiveDuration(const Duration(minutes: 60));

      final json = builder.build();

      expect(json['default_auto_archive_duration'], 60);
      expect(json.containsKey('auto_archive_duration'), isFalse);
    });
  });
}
