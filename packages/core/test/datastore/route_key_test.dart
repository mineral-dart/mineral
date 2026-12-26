import 'package:mineral/src/infrastructure/internals/datastore/route_key.dart';
import 'package:test/test.dart';

void main() {
  group('RouteKey', () {
    test('preserves channel id as major parameter', () {
      final a = RouteKey('GET', '/channels/123456789012345678/messages');
      final b = RouteKey('GET', '/channels/987654321098765432/messages');
      expect(a, isNot(equals(b)));
    });

    test('preserves guild id as major parameter', () {
      final a = RouteKey('GET', '/guilds/123456789012345678/members');
      final b = RouteKey('GET', '/guilds/987654321098765432/members');
      expect(a, isNot(equals(b)));
    });

    test('replaces minor snowflakes with placeholder', () {
      final a = RouteKey(
        'GET',
        '/channels/111111111111111111/messages/222222222222222222',
      );
      final b = RouteKey(
        'GET',
        '/channels/111111111111111111/messages/333333333333333333',
      );
      expect(a, equals(b));
    });

    test('different methods produce different keys', () {
      final get = RouteKey('GET', '/channels/111111111111111111');
      final del = RouteKey('DELETE', '/channels/111111111111111111');
      expect(get, isNot(equals(del)));
    });

    test('DELETE message has special bucket', () {
      final delMsg = RouteKey(
        'DELETE',
        '/channels/111111111111111111/messages/222222222222222222',
      );
      final getMsg = RouteKey(
        'GET',
        '/channels/111111111111111111/messages/222222222222222222',
      );
      expect(delMsg.normalizedPath, isNot(equals(getMsg.normalizedPath)));
    });

    test('webhook id and token preserved', () {
      final a = RouteKey('POST', '/webhooks/111111111111111111/abctoken');
      final b = RouteKey('POST', '/webhooks/222222222222222222/abctoken');
      expect(a, isNot(equals(b)));
    });

    test('reaction emoji is normalized away', () {
      final a = RouteKey(
        'PUT',
        '/channels/111111111111111111/messages/222222222222222222/reactions/%F0%9F%94%A5/@me',
      );
      final b = RouteKey(
        'PUT',
        '/channels/111111111111111111/messages/333333333333333333/reactions/%F0%9F%92%A1/@me',
      );
      expect(a, equals(b));
    });

    test('strips query string', () {
      final a = RouteKey('GET', '/users/@me?foo=bar');
      final b = RouteKey('GET', '/users/@me');
      expect(a, equals(b));
    });

    test('method is uppercased', () {
      final a = RouteKey('get', '/users/@me');
      final b = RouteKey('GET', '/users/@me');
      expect(a, equals(b));
    });

    test('hashCode is consistent with equality', () {
      final a = RouteKey('GET', '/users/@me');
      final b = RouteKey('GET', '/users/@me');
      expect(a.hashCode, equals(b.hashCode));
    });
  });

  group('RouteKey.redactedString — token masking (CWE-532)', () {
    test('webhook token is masked in redactedString', () {
      final key = RouteKey(
        'POST',
        '/webhooks/111111111111111111/supersecrettoken',
      );
      expect(
        key.redactedString,
        equals('POST /webhooks/111111111111111111/***'),
      );
    });

    test('interaction token is masked in redactedString', () {
      final key = RouteKey(
        'POST',
        '/interactions/111111111111111111/supersecrettoken',
      );
      expect(key.redactedString, equals('POST /interactions/{id}/***'));
    });

    test('normal route is unchanged in redactedString', () {
      final key = RouteKey('GET', '/channels/111111111111111111/messages');
      expect(
        key.redactedString,
        equals('GET /channels/111111111111111111/messages'),
      );
    });

    test('users route is unchanged in redactedString', () {
      final key = RouteKey('GET', '/users/@me');
      expect(key.redactedString, equals('GET /users/@me'));
    });

    test('webhook bucketing key (normalizedPath) is preserved raw', () {
      final key = RouteKey(
        'POST',
        '/webhooks/111111111111111111/supersecrettoken',
      );
      // normalizedPath must contain the actual token for bucketing
      expect(
        key.normalizedPath,
        equals('/webhooks/111111111111111111/supersecrettoken'),
      );
    });

    test('interaction bucketing key (normalizedPath) is preserved raw', () {
      final key = RouteKey(
        'POST',
        '/interactions/111111111111111111/supersecrettoken',
      );
      expect(key.normalizedPath, equals('/interactions/{id}/supersecrettoken'));
    });

    test('two webhooks with same id+token map to same bucket', () {
      final a = RouteKey(
        'POST',
        '/webhooks/111111111111111111/supersecrettoken',
      );
      final b = RouteKey(
        'POST',
        '/webhooks/111111111111111111/supersecrettoken',
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('two webhooks with different tokens map to different buckets', () {
      final a = RouteKey('POST', '/webhooks/111111111111111111/tokenA');
      final b = RouteKey('POST', '/webhooks/111111111111111111/tokenB');
      expect(a, isNot(equals(b)));
    });

    test(
      'webhook route with trailing sub-path masks only the token segment',
      () {
        final key = RouteKey(
          'POST',
          '/webhooks/111111111111111111/supersecrettoken/slack',
        );
        expect(
          key.redactedString,
          equals('POST /webhooks/111111111111111111/***/slack'),
        );
      },
    );

    test('toString does not contain the webhook or interaction token', () {
      final webhook = RouteKey(
        'POST',
        '/webhooks/111111111111111111/supersecrettoken',
      );
      final interaction = RouteKey(
        'POST',
        '/interactions/222222222222222222/supersecrettoken/callback',
      );

      expect(webhook.toString(), isNot(contains('supersecrettoken')));
      expect(webhook.toString(), equals(webhook.redactedString));
      expect(interaction.toString(), isNot(contains('supersecrettoken')));
      expect(interaction.toString(), equals(interaction.redactedString));
    });
  });

  group('RouteKey.template and majorParameter', () {
    test('template is shared across channels, major parameter is not', () {
      final a = RouteKey('GET', '/channels/111111111111111111/messages');
      final b = RouteKey('GET', '/channels/222222222222222222/messages');
      expect(a.template, equals(b.template));
      expect(a.template, equals('GET /channels/{channel}/messages'));
      expect(a.majorParameter, equals('111111111111111111'));
      expect(b.majorParameter, equals('222222222222222222'));
    });

    test('guild major parameter', () {
      final key = RouteKey('GET', '/guilds/111111111111111111/members');
      expect(key.template, equals('GET /guilds/{guild}/members'));
      expect(key.majorParameter, equals('111111111111111111'));
    });

    test('minor snowflakes are not part of the major parameter', () {
      final a = RouteKey(
        'GET',
        '/channels/111111111111111111/messages/222222222222222222',
      );
      final b = RouteKey(
        'GET',
        '/channels/111111111111111111/messages/333333333333333333',
      );
      expect(a.template, equals(b.template));
      expect(a.majorParameter, equals(b.majorParameter));
    });

    test('webhook major parameter is the id plus the token hash, never the '
        'raw token', () {
      final a = RouteKey(
        'PATCH',
        '/webhooks/333333333333333333/tokenA/messages/@original',
      );
      final b = RouteKey(
        'PATCH',
        '/webhooks/333333333333333333/tokenB/messages/@original',
      );
      expect(a.template, equals(b.template));
      expect(
        a.template,
        equals('PATCH /webhooks/{webhook}/{token}/messages/@original'),
      );
      expect(a.majorParameter, isNot(equals(b.majorParameter)));
      expect(
        a.majorParameter,
        equals('333333333333333333:${'tokenA'.hashCode}'),
      );
      expect(a.majorParameter, isNot(contains('tokenA')));
      expect(a.template, isNot(contains('tokenA')));
    });

    test('interaction major parameter is the id plus the token hash', () {
      final a = RouteKey(
        'POST',
        '/interactions/444444444444444444/tokenA/callback',
      );
      final b = RouteKey(
        'POST',
        '/interactions/444444444444444444/tokenB/callback',
      );
      expect(a.template, equals(b.template));
      expect(
        a.majorParameter,
        equals('444444444444444444:${'tokenA'.hashCode}'),
      );
      expect(a.majorParameter, isNot(equals(b.majorParameter)));
      expect(a.majorParameter, isNot(contains('tokenA')));
    });

    test('route without major parameter has an empty one', () {
      final key = RouteKey('GET', '/users/@me');
      expect(key.template, equals('GET /users/@me'));
      expect(key.majorParameter, isEmpty);
    });

    test('template holds no invite or guild template code', () {
      expect(
        RouteKey('GET', '/invites/abc123').template,
        equals('GET /invites/{code}'),
      );
      expect(
        RouteKey(
          'PATCH',
          '/guilds/111111111111111111/templates/abc123',
        ).template,
        equals('PATCH /guilds/{guild}/templates/{code}'),
      );
    });

    test('delete message keeps its own template', () {
      final del = RouteKey(
        'DELETE',
        '/channels/111111111111111111/messages/222222222222222222',
      );
      expect(
        del.template,
        equals('DELETE /channels/{channel}/messages/{id}::delete-message'),
      );
    });
  });
}
