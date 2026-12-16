import 'package:mineral/api.dart';
import 'package:mineral/src/api/common/components/label.dart';
import 'package:test/test.dart';

void main() {
  group('FileUpload', () {
    test('serializes every field', () {
      final upload = FileUpload(
        'bug',
        minValues: 1,
        maxValues: 10,
        isRequired: true,
        fileTypes: ['image', '.pdf'],
      );

      expect(upload.toJson(), {
        'type': 19,
        'custom_id': 'bug',
        'min_values': 1,
        'max_values': 10,
        'required': true,
        'file_types': ['image', '.pdf'],
      });
    });

    test('omits every optional field when unset', () {
      expect(FileUpload('a').toJson(), {'type': 19, 'custom_id': 'a'});
    });

    test('accepts min_values 0 when not required', () {
      expect(
        FileUpload('a', minValues: 0, isRequired: false).toJson()['min_values'],
        0,
      );
    });

    test('rejects a bad custom id', () {
      expect(() => FileUpload(''), throwsArgumentError);
      expect(() => FileUpload('a' * 101), throwsArgumentError);
      expect(FileUpload('a' * 100).customId, 'a' * 100);
    });

    test('rejects min_values out of 0..10', () {
      expect(
        () => FileUpload('a', minValues: -1, isRequired: false),
        throwsArgumentError,
      );
      expect(() => FileUpload('a', minValues: 11), throwsArgumentError);
    });

    test('rejects max_values out of 1..10', () {
      expect(() => FileUpload('a', maxValues: 0), throwsArgumentError);
      expect(() => FileUpload('a', maxValues: 11), throwsArgumentError);
    });

    test('rejects min_values above max_values', () {
      expect(
        () => FileUpload('a', minValues: 3, maxValues: 2),
        throwsArgumentError,
      );
    });

    test('rejects min_values 0 when required is omitted or true', () {
      expect(() => FileUpload('a', minValues: 0), throwsArgumentError);
      expect(
        () => FileUpload('a', minValues: 0, isRequired: true),
        throwsArgumentError,
      );
    });

    test('rejects more than 10 file types', () {
      expect(
        () => FileUpload('a', fileTypes: [for (var i = 0; i < 11; i++) '.e$i']),
        throwsArgumentError,
      );
      expect(
        FileUpload(
          'a',
          fileTypes: [for (var i = 0; i < 10; i++) '.e$i'],
        ).fileTypes,
        hasLength(10),
      );
    });

    test('rejects an invalid file type', () {
      expect(() => FileUpload('a', fileTypes: ['pdf']), throwsArgumentError);
      expect(() => FileUpload('a', fileTypes: ['.']), throwsArgumentError);
      expect(() => FileUpload('a', fileTypes: ['']), throwsArgumentError);
      expect(() => FileUpload('a', fileTypes: ['Image']), throwsArgumentError);
    });

    test('accepts the group names and dot-prefixed extensions', () {
      expect(
        FileUpload(
          'a',
          fileTypes: ['image', 'video', 'audio', '.PDF'],
        ).fileTypes,
        ['image', 'video', 'audio', '.PDF'],
      );
    });
  });

  group('ModalBuilder.addFileUpload', () {
    test('wraps the file upload in a label', () {
      final modal = ModalBuilder('m')
        ..setTitle('t')
        ..addFileUpload(
          customId: 'bug',
          label: 'Screenshot',
          description: 'Attach it',
          minValues: 1,
          maxValues: 3,
          isRequired: true,
          fileTypes: ['image'],
        );

      expect(modal.build()['components'], [
        Label(
          label: 'Screenshot',
          description: 'Attach it',
          component: FileUpload(
            'bug',
            minValues: 1,
            maxValues: 3,
            isRequired: true,
            fileTypes: ['image'],
          ),
        ).toJson(),
      ]);
      final label = (modal.build()['components'] as List).single as Map;
      expect(label['type'], 18);
      expect((label['component'] as Map)['type'], 19);
    });

    test('propagates validation errors', () {
      expect(
        () => ModalBuilder(
          'm',
        ).addFileUpload(customId: 'a', label: 'l', fileTypes: ['pdf']),
        throwsArgumentError,
      );
    });
  });
}
