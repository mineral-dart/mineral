import 'package:mineral/api.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/channel_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/parts/invite_part.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_segment.dart';
import 'package:test/test.dart';

import '../helpers/fake_datastore.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_marshaller.dart';

void main() {
  group('idSegment', () {
    test('accepts a string, an int and a Snowflake', () {
      expect(idSegment('123'), '123');
      expect(idSegment(123), '123');
      expect(idSegment(Snowflake('123')), '123');
    });

    for (final id in [null, '', 'abc', '1/../2', '1?a=b', '1\n', '-1']) {
      test('refuses ${id == null ? 'null' : Uri.encodeComponent(id)}', () {
        expect(() => idSegment(id), throwsArgumentError);
      });
    }
  });

  group('textSegment', () {
    test('keeps a plain code', () {
      expect(textSegment('aB3-_x'), 'aB3-_x');
    });

    test('encodes the characters that would change the route', () {
      expect(textSegment('a/b?c#d'), 'a%2Fb%3Fc%23d');
    });

    for (final code in ['', '.', '..']) {
      test('refuses "$code"', () {
        expect(() => textSegment(code), throwsArgumentError);
      });
    }
  });

  group('parts', () {
    late FakeHttpClient http;
    late FakeDataStore dataStore;

    setUp(() {
      http = FakeHttpClient();
      dataStore = FakeDataStore(http);
    });

    test('a channel id with a path sends no request', () async {
      final part = ChannelPart(FakeMarshaller(), dataStore);

      await expectLater(
        part.delete('1/../../guilds/2', reason: null),
        throwsArgumentError,
      );
      expect(http.calls, isEmpty);
    });

    test('an invite code with a slash stays in its segment', () async {
      final part = InvitePart(FakeMarshaller(), dataStore);

      await part.delete('abc/target-users', reason: null);

      expect(http.calls.single.path, '/invites/abc%2Ftarget-users');
    });
  });
}
