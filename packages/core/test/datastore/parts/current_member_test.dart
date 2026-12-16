import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/member_part.dart';
import 'package:test/test.dart';

import '../../helpers/fake_datastore.dart';
import '../../helpers/fake_http_client.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_response.dart';
import '../../helpers/ioc_test_helper.dart';

void main() {
  group('MemberPart.updateCurrent', () {
    late FakeHttpClient http;
    late MemberPart part;
    late void Function() restoreIoc;
    late Directory dir;

    setUp(() {
      http = FakeHttpClient([
        FakeResponse<Map<String, dynamic>>(200, {
          'user': {'id': '111', 'username': 'bot'},
          'nick': 'New',
          'roles': <String>[],
          'flags': 0,
          'joined_at': '2020-01-01T00:00:00.000000+00:00',
        }),
      ]);
      final dataStore = FakeDataStore(http);
      restoreIoc = createTestIoc(dataStore: dataStore).restore;
      part = MemberPart(FakeMarshaller(), dataStore);
      dir = Directory.systemTemp.createTempSync('mineral_img');
    });

    tearDown(() {
      restoreIoc();
      dir.deleteSync(recursive: true);
    });

    test('PATCHes /guilds/:id/members/@me with only the given keys', () async {
      final member = await part.updateCurrent(guildId: '222', nickname: 'New');

      expect(http.calls.single.method, equals('PATCH'));
      expect(http.calls.single.path, equals('/guilds/222/members/@me'));
      expect(http.requests.single.body, equals({'nick': 'New'}));
      expect(member.id, equals(Snowflake('111')));
      expect(member.guildId, equals(Snowflake('222')));
    });

    test('sends images as data URIs and the bio', () async {
      final file = File('${dir.path}/a.png')..writeAsBytesSync([1, 2, 3]);
      final avatar = Image.file(file);
      final banner = Image.file(file);

      await part.updateCurrent(
        guildId: '222',
        avatar: avatar,
        banner: banner,
        bio: 'hello',
      );

      expect(
        http.requests.single.body,
        equals({
          'avatar': avatar.base64,
          'banner': banner.base64,
          'bio': 'hello',
        }),
      );
      expect(avatar.base64, startsWith('data:image/png;base64,'));
    });

    test('sends an empty body when nothing is given', () async {
      await part.updateCurrent(guildId: '222');

      expect(http.requests.single.body, equals(<String, dynamic>{}));
    });
  });
}
