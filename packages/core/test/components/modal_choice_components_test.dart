import 'package:mineral/api.dart';
import 'package:mineral/src/api/common/components/label.dart';
import 'package:test/test.dart';

List<RadioGroupOption> _radio(int count) => [
  for (var i = 0; i < count; i++) RadioGroupOption(label: 'L$i', value: 'v$i'),
];

List<CheckboxGroupOption> _checks(int count) => [
  for (var i = 0; i < count; i++)
    CheckboxGroupOption(label: 'L$i', value: 'v$i'),
];

void main() {
  test('ComponentType exposes the new values', () {
    expect(ComponentType.fileUpload.value, 19);
    expect(ComponentType.radioGroup.value, 21);
    expect(ComponentType.checkboxGroup.value, 22);
    expect(ComponentType.checkbox.value, 23);
  });

  group('RadioGroup', () {
    test('serializes every field', () {
      final group = RadioGroup(
        'size',
        options: [
          RadioGroupOption(
            label: 'Small',
            value: 's',
            description: 'tiny',
            isDefault: true,
          ),
          RadioGroupOption(label: 'Large', value: 'l'),
        ],
        isRequired: false,
      );

      expect(group.toJson(), {
        'type': 21,
        'custom_id': 'size',
        'options': [
          {
            'label': 'Small',
            'value': 's',
            'description': 'tiny',
            'default': true,
          },
          {'label': 'Large', 'value': 'l'},
        ],
        'required': false,
      });
    });

    test('omits required when unset', () {
      expect(
        RadioGroup('a', options: _radio(2)).toJson().containsKey('required'),
        isFalse,
      );
    });

    test('accepts 2 and 10 options', () {
      expect(RadioGroup('a', options: _radio(2)), isA<RadioGroup>());
      expect(RadioGroup('a', options: _radio(10)), isA<RadioGroup>());
    });

    test('rejects 1 and 11 options', () {
      expect(
        () => RadioGroup('a', options: _radio(1)),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => RadioGroup('a', options: _radio(11)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a custom id out of 1-100 characters', () {
      expect(
        () => RadioGroup('', options: _radio(2)),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => RadioGroup('a' * 101, options: _radio(2)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects an option value, label or description over 100', () {
      expect(
        () => RadioGroupOption(label: 'a', value: 'v' * 101),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => RadioGroupOption(label: 'l' * 101, value: 'v'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => RadioGroupOption(label: 'a', value: 'v', description: 'd' * 101),
        throwsA(isA<ArgumentError>()),
      );
      expect(RadioGroupOption(label: 'a', value: 'v' * 100).value.length, 100);
    });
  });

  group('CheckboxGroup', () {
    test('serializes every field', () {
      final group = CheckboxGroup(
        'toppings',
        options: [
          CheckboxGroupOption(
            label: 'Cheese',
            value: 'c',
            description: 'extra',
            isDefault: true,
          ),
          CheckboxGroupOption(label: 'Ham', value: 'h'),
        ],
        minValues: 1,
        maxValues: 2,
        isRequired: true,
      );

      expect(group.toJson(), {
        'type': 22,
        'custom_id': 'toppings',
        'options': [
          {
            'label': 'Cheese',
            'value': 'c',
            'description': 'extra',
            'default': true,
          },
          {'label': 'Ham', 'value': 'h'},
        ],
        'min_values': 1,
        'max_values': 2,
        'required': true,
      });
    });

    test('omits optional fields when unset', () {
      final json = CheckboxGroup('a', options: _checks(1)).toJson();

      expect(json.keys, unorderedEquals(['type', 'custom_id', 'options']));
    });

    test('accepts 1 and 10 options, rejects 0 and 11', () {
      expect(CheckboxGroup('a', options: _checks(1)), isA<CheckboxGroup>());
      expect(CheckboxGroup('a', options: _checks(10)), isA<CheckboxGroup>());
      expect(
        () => CheckboxGroup('a', options: _checks(0)),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CheckboxGroup('a', options: _checks(11)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects min_values and max_values out of bounds', () {
      expect(
        () => CheckboxGroup('a', options: _checks(2), minValues: 11),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CheckboxGroup('a', options: _checks(2), minValues: -1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CheckboxGroup('a', options: _checks(2), maxValues: 0),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CheckboxGroup('a', options: _checks(2), maxValues: 11),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () =>
            CheckboxGroup('a', options: _checks(3), minValues: 3, maxValues: 2),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('min_values 0 needs the group to be not required', () {
      expect(
        () => CheckboxGroup('a', options: _checks(2), minValues: 0),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => CheckboxGroup(
          'a',
          options: _checks(2),
          minValues: 0,
          isRequired: true,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        CheckboxGroup(
          'a',
          options: _checks(2),
          minValues: 0,
          isRequired: false,
        ).toJson()['min_values'],
        0,
      );
    });

    test('rejects an option value over 100 characters', () {
      expect(
        () => CheckboxGroupOption(label: 'a', value: 'v' * 101),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('Checkbox', () {
    test('serializes with and without default', () {
      expect(Checkbox('c').toJson(), {'type': 23, 'custom_id': 'c'});
      expect(Checkbox('c', isDefault: true).toJson(), {
        'type': 23,
        'custom_id': 'c',
        'default': true,
      });
    });

    test('rejects a custom id out of 1-100 characters', () {
      expect(() => Checkbox(''), throwsA(isA<ArgumentError>()));
      expect(() => Checkbox('a' * 101), throwsA(isA<ArgumentError>()));
    });
  });

  group('Label', () {
    test('wraps the new components', () {
      final label = Label(label: 'L', component: Checkbox('c'));

      expect((label.toJson()['component'] as Map)['type'], 23);
    });
  });

  group('ModalBuilder', () {
    Map<String, dynamic> row(ModalBuilder b) =>
        (b.build()['components'] as List).single as Map<String, dynamic>;

    test('addRadioGroup wraps a radio group in a label', () {
      final modal = ModalBuilder('m')
        ..addRadioGroup(
          customId: 'size',
          label: 'Size',
          description: 'pick',
          options: _radio(2),
          isRequired: false,
        );

      final json = row(modal);
      expect(json['type'], 18);
      expect(json['label'], 'Size');
      expect(json['description'], 'pick');
      final component = json['component'] as Map<String, dynamic>;
      expect(component['type'], 21);
      expect(component['custom_id'], 'size');
      expect(component['required'], isFalse);
      expect(component['options'], hasLength(2));
    });

    test('addCheckboxGroup wraps a checkbox group in a label', () {
      final modal = ModalBuilder('m')
        ..addCheckboxGroup(
          customId: 'tops',
          label: 'Toppings',
          options: _checks(3),
          minValues: 1,
          maxValues: 2,
          isRequired: true,
        );

      final json = row(modal);
      expect(json['type'], 18);
      expect(json['description'], isNull);
      final component = json['component'] as Map<String, dynamic>;
      expect(component['type'], 22);
      expect(component['min_values'], 1);
      expect(component['max_values'], 2);
      expect(component['required'], isTrue);
    });

    test('addCheckbox wraps a checkbox in a label', () {
      final modal = ModalBuilder('m')
        ..addCheckbox(
          customId: 'like',
          label: 'Do you like me?',
          description: 'be honest',
          isDefault: true,
        );

      final json = row(modal);
      expect(json['label'], 'Do you like me?');
      expect(json['description'], 'be honest');
      expect(json['component'], {
        'type': 23,
        'custom_id': 'like',
        'default': true,
      });
    });
  });
}
