import 'package:mineral/api.dart';
import 'package:test/test.dart';

void main() {
  group('AllowedMentions', () {
    test('none suppresses every ping', () {
      expect(
        const AllowedMentions.none().toJson(),
        equals({'parse': <String>[], 'replied_user': false}),
      );
    });

    test('serializes ids as strings and omits empty lists', () {
      final mentions = AllowedMentions(
        parse: {AllowedMentionType.everyone},
        users: [Snowflake('140245257416736768')],
        repliedUser: true,
      );

      expect(
        mentions.toJson(),
        equals({
          'parse': ['everyone'],
          'users': ['140245257416736768'],
          'replied_user': true,
        }),
      );
    });

    test('serializes roles', () {
      final mentions = AllowedMentions(
        parse: {AllowedMentionType.users},
        roles: [Snowflake('165511591545143296')],
      );

      expect(
        mentions.toJson(),
        equals({
          'parse': ['users'],
          'roles': ['165511591545143296'],
          'replied_user': false,
        }),
      );
    });

    test('rejects parsing users along with a users list', () {
      expect(
        () => AllowedMentions(
          parse: {AllowedMentionType.users},
          users: [Snowflake('1')],
        ),
        throwsArgumentError,
      );
    });

    test('rejects parsing roles along with a roles list', () {
      expect(
        () => AllowedMentions(
          parse: {AllowedMentionType.roles},
          roles: [Snowflake('1')],
        ),
        throwsArgumentError,
      );
    });

    test('accepts 100 users and rejects 101', () {
      List<Snowflake> ids(int n) => [
        for (var i = 1; i <= n; i++) Snowflake('$i'),
      ];

      expect(AllowedMentions(users: ids(100)).users, hasLength(100));
      expect(() => AllowedMentions(users: ids(101)), throwsArgumentError);
      expect(() => AllowedMentions(roles: ids(101)), throwsArgumentError);
    });
  });

  group('MessageBuilder.allowedMentions', () {
    test('is unset by default', () {
      expect(MessageBuilder().allowedMentions, isNull);
    });

    test('is kept by copy and copyWith', () {
      final builder = MessageBuilder.text('hi')
        ..allowedMentions = const AllowedMentions.none();

      expect(builder.copy().allowedMentions, isNotNull);
      expect(
        builder.copyWith(MessageBuilder.text('x')).allowedMentions,
        isNotNull,
      );
    });

    test('copyWith falls back to the other builder setting', () {
      final base = MessageBuilder.text('a');
      final other = MessageBuilder.text('b')
        ..allowedMentions = const AllowedMentions.none();
      final own = MessageBuilder.text('c')
        ..allowedMentions = AllowedMentions(parse: {AllowedMentionType.users});

      expect(base.copyWith(other).allowedMentions, same(other.allowedMentions));
      expect(own.copyWith(other).allowedMentions, same(own.allowedMentions));
    });

    test('does not leak nested builder settings into components', () {
      final nested = MessageBuilder.text('inner')
        ..allowedMentions = const AllowedMentions.none();
      final builder = MessageBuilder()..addContainer(builder: nested);

      expect(builder.allowedMentions, isNull);
      expect(builder.build().toString(), isNot(contains('allowed_mentions')));
    });
  });
}
