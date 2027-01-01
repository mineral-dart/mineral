import 'dart:convert';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:test/test.dart';

import '../packets/helpers/packet_test_helpers.dart';

final class _RecordingGuildPart implements GuildPartContract {
  late Guild guild;
  Object? id;
  Map<String, dynamic>? payload;
  String? reason;

  @override
  Future<Guild> update(
    Object id,
    Map<String, dynamic> payload, {
    String? reason,
  }) async {
    this.id = id;
    this.payload = payload;
    this.reason = reason;
    return guild;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  const guildId = '123456789012345678';
  const bytes = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x01, 0x02];
  final expected = 'data:image/png;base64,${base64.encode(bytes)}';

  late Directory tmp;
  late File file;
  late _RecordingGuildPart part;
  late Guild guild;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('guild_assets_test');
    file = File('${tmp.path}/image.png')..writeAsBytesSync(bytes);
    part = _RecordingGuildPart();
    guild = buildMinimalGuild(
      guildId,
      buildCtx(dataStore: buildMockDs(guild: part)),
    );
    part.guild = guild;
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  group('GuildAsset setters send image data', () {
    test('setIcon sends the file as a base64 data URI', () async {
      await guild.assets.setIcon(file, reason: 'because');

      expect(part.id, guildId);
      expect(part.payload, {'icon': expected});
      expect(part.reason, 'because');
    });

    test('setBanner sends the file as a base64 data URI', () async {
      await guild.assets.setBanner(file);

      expect(part.payload, {'banner': expected});
      expect(part.reason, isNull);
    });

    test('setSplash sends the file as a base64 data URI', () async {
      await guild.assets.setSplash(file);

      expect(part.payload, {'splash': expected});
    });

    test('setDiscoverySplash sends the file as a base64 data URI', () async {
      await guild.assets.setDiscoverySplash(file);

      expect(part.payload, {'discovery_splash': expected});
    });

    test('a missing file throws before any request', () async {
      final missing = File('${tmp.path}/missing.png');

      await expectLater(guild.assets.setIcon(missing), throwsArgumentError);
      expect(part.payload, isNull);
    });
  });
}
