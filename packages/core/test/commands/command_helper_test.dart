import 'package:mineral/src/api/common/commands/builder/translation.dart';
import 'package:mineral/src/api/common/commands/command_helper.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/infrastructure/io/exceptions/command_name_exception.dart';
import 'package:test/test.dart';

void main() {
  group('CommandHelper', () {
    final helper = CommandHelper();

    group('verifyName', () {
      test('accepts simple alphanumeric names', () {
        expect(() => helper.verifyName('ping'), returnsNormally);
        expect(() => helper.verifyName('ban'), returnsNormally);
        expect(() => helper.verifyName('hello123'), returnsNormally);
      });

      test('accepts names with hyphens and underscores', () {
        expect(() => helper.verifyName('my-command'), returnsNormally);
        expect(() => helper.verifyName('my_command'), returnsNormally);
        expect(() => helper.verifyName('a-b_c'), returnsNormally);
      });

      test('accepts the modifier apostrophe and rejects the straight one', () {
        expect(() => helper.verifyName('l\u02BCid'), returnsNormally);
        expect(
          () => helper.verifyName("l'id"),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('accepts single character names', () {
        expect(() => helper.verifyName('a'), returnsNormally);
        expect(() => helper.verifyName('1'), returnsNormally);
      });

      test('accepts names up to 32 characters', () {
        final name = 'a' * 32;
        expect(() => helper.verifyName(name), returnsNormally);
      });

      test('accepts unicode Hindi characters', () {
        expect(
          () => helper.verifyName('\u0915\u092E\u093E\u0902\u0921'),
          returnsNormally,
        );
      });

      test('accepts unicode Thai characters', () {
        expect(
          () => helper.verifyName('\u0E04\u0E33\u0E2A\u0E31\u0E48\u0E07'),
          returnsNormally,
        );
      });

      test('accepts accented Latin letters', () {
        expect(() => helper.verifyName('échanger'), returnsNormally);
        expect(() => helper.verifyName('über'), returnsNormally);
        expect(() => helper.verifyName('straße'), returnsNormally);
        expect(() => helper.verifyName('año'), returnsNormally);
      });

      test('accepts Cyrillic and CJK letters', () {
        expect(() => helper.verifyName('привет'), returnsNormally);
        expect(() => helper.verifyName('你好'), returnsNormally);
        expect(() => helper.verifyName('コマンド'), returnsNormally);
        expect(() => helper.verifyName('명령어'), returnsNormally);
      });

      test('accepts digits from other scripts', () {
        expect(() => helper.verifyName('cmd\u0663'), returnsNormally);
        expect(() => helper.verifyName('\uFF11\uFF12'), returnsNormally);
      });

      test('accepts 32 accented characters and rejects 33', () {
        expect(() => helper.verifyName('é' * 32), returnsNormally);
        expect(
          () => helper.verifyName('é' * 33),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('rejects spaces and punctuation next to accented letters', () {
        expect(
          () => helper.verifyName('échanger tout'),
          throwsA(isA<CommandNameException>()),
        );
        expect(
          () => helper.verifyName('échanger!'),
          throwsA(isA<CommandNameException>()),
        );
        expect(
          () => helper.verifyName('\u{1F600}'),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('accepts uppercase names that are lowercased by the builder', () {
        expect(() => helper.verifyName('Ping'), returnsNormally);
        expect(() => helper.verifyName('ÉCHANGER'), returnsNormally);
      });

      test('rejects names with spaces', () {
        expect(
          () => helper.verifyName('my command'),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('rejects empty names', () {
        expect(
          () => helper.verifyName(''),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('rejects names longer than 32 characters', () {
        final name = 'a' * 33;
        expect(
          () => helper.verifyName(name),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('rejects names with special characters', () {
        expect(
          () => helper.verifyName('hello!'),
          throwsA(isA<CommandNameException>()),
        );
        expect(
          () => helper.verifyName('cmd@name'),
          throwsA(isA<CommandNameException>()),
        );
        expect(
          () => helper.verifyName('test#1'),
          throwsA(isA<CommandNameException>()),
        );
        expect(
          () => helper.verifyName('a+b'),
          throwsA(isA<CommandNameException>()),
        );
      });

      test('rejects names with dots', () {
        expect(
          () => helper.verifyName('cmd.name'),
          throwsA(isA<CommandNameException>()),
        );
      });
    });

    group('extractTranslations', () {
      test('extracts translations for matching key', () {
        final translation = Translation({
          'name': {Lang.fr: 'commande', Lang.enUS: 'command'},
        });

        final result = helper.extractTranslations('name', translation);

        expect(result, isNotNull);
        expect(result!['fr'], 'commande');
        expect(result['en-US'], 'command');
      });

      test('returns null for non-matching key', () {
        final translation = Translation({
          'name': {Lang.fr: 'commande'},
        });

        final result = helper.extractTranslations('description', translation);
        expect(result, isNull);
      });

      test('handles multiple languages', () {
        final translation = Translation({
          'description': {
            Lang.fr: 'desc fr',
            Lang.de: 'desc de',
            Lang.ja: 'desc ja',
            Lang.ko: 'desc ko',
          },
        });

        final result = helper.extractTranslations('description', translation);

        expect(result, isNotNull);
        expect(result!.length, 4);
        expect(result['fr'], 'desc fr');
        expect(result['de'], 'desc de');
        expect(result['ja'], 'desc ja');
        expect(result['ko'], 'desc ko');
      });

      test('handles empty translations map', () {
        final translation = Translation({});
        final result = helper.extractTranslations('name', translation);
        expect(result, isNull);
      });
    });
  });
}
